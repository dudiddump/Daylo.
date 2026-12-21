import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart' show compute;

import 'package:file_selector/file_selector.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';

class TimelineImportService {
  static String key(String uid) => 'daylo_timeline_summary_$uid';
  static const _maxBytes = 25 * 1024 * 1024;
  static const boxName = 'daylo_timeline_summaries';

  static Future<Box<String>>? _opening;
  static final _changes = StreamController<({String uid, Map<String, int>? summary})>.broadcast();
  static String _fallbackKey(String uid) => '${key(uid)}_fallback';

  /// Notifies open Footprint views only after a verified local write or clear.
  static Stream<Map<String, int>?> changes(String uid) => _changes.stream
      .where((event) => event.uid == uid).map((event) => event.summary);

  static Future<Box<String>> _box() async {
    if (Hive.isBoxOpen(boxName)) return Hive.box<String>(boxName);
    try {
      return await (_opening ??= _open());
    } finally {
      _opening = null;
    }
  }

  static Future<Box<String>> _open() async {
    await Hive.initFlutter();
    return Hive.openBox<String>(boxName);
  }

  static Map<String, int> _decode(String raw) {
    final value = jsonDecode(raw) as Map<String, dynamic>;
    return {
      'visits': value['visits'] as int,
      'places': value['places'] as int,
      'unidentified': value['unidentified'] as int,
    };
  }

  static Future<Map<String, int>?> read(String uid) async {
    SharedPreferences? prefs;
    try {
      prefs = await SharedPreferences.getInstance();
      // A verified fallback write is newer than any older Hive copy.
      final fallback = prefs.getString(_fallbackKey(uid));
      if (fallback != null) return _decode(fallback);
    } catch (_) {
      // Storage backends can fail independently. Try Hive too.
    }
    var hiveUnavailable = false;
    String? raw;
    try {
      raw = (await _box()).get(key(uid));
    } catch (_) {
      hiveUnavailable = true;
    }
    raw ??= prefs?.getString(key(uid));
    if (raw != null) return _decode(raw);
    if (hiveUnavailable) throw StateError('Could not open local Timeline storage.');
    return null;
  }

  static Future<Map<String, int>?> pick() async {
    final file = await openFile(
      acceptedTypeGroups: [
        const XTypeGroup(label: 'Timeline JSON', extensions: ['json'],
          mimeTypes: ['application/json', 'text/plain'],
          uniformTypeIdentifiers: ['public.json']),
      ],
    );
    if (file == null) {
      return null;
    }
    if (await file.length() > _maxBytes) {
      throw const FormatException('Choose a JSON export smaller than 25 MB.');
    }
    final bytes = await file.readAsBytes();
    if (bytes.length > _maxBytes) {
      throw const FormatException('Choose a JSON export smaller than 25 MB.');
    }
    return compute(parseTimeline, bytes);
  }

  static Map<String, int> parseTimeline(List<int> bytes) {
    if (bytes.length > _maxBytes) {
      throw const FormatException('Choose a JSON export smaller than 25 MB.');
    }
    final dynamic decoded;
    try {
      decoded = jsonDecode(utf8.decode(bytes).replaceFirst(RegExp(r'^\uFEFF'), ''));
    } on FormatException {
      throw const FormatException('This file is not valid UTF-8 JSON.');
    }
    final List<dynamic> entries;
    if (decoded is List) {
      entries = decoded;
    } else if (decoded is Map && decoded['semanticSegments'] is List) {
      entries = decoded['semanticSegments'] as List;
    } else if (decoded is Map && decoded['timelineObjects'] is List) {
      entries = decoded['timelineObjects'] as List;
    } else {
      throw const FormatException(
        'Unsupported Timeline format. Export semantic visits as JSON.',
      );
    }
    var visits = 0;
    var unknown = 0;
    final places = <String>{};
    var recognized = false;
    for (final entry in entries) {
      if (entry is! Map) {
        continue;
      }
      if (entry.containsKey('visit') ||
          entry.containsKey('placeVisit') ||
          entry.containsKey('activity') ||
          entry.containsKey('activitySegment') ||
          entry.containsKey('timelinePath')) {
        recognized = true;
      }
      final visit = entry['visit'] ?? entry['placeVisit'];
      if (visit is! Map) {
        continue;
      }
      visits++;
      final candidate = visit['topCandidate'] ?? visit['location'];
      final id = candidate is Map
          ? (candidate['placeId'] ?? candidate['placeID'])
          : null;
      if (id is String && id.trim().isNotEmpty) {
        places.add(id.trim());
      } else {
        unknown++;
      }
    }
    if (!recognized && entries.isNotEmpty) {
      throw const FormatException(
        'No recognized semantic Timeline entries. Raw GPS history is not supported.',
      );
    }
    return {'visits': visits, 'places': places.length, 'unidentified': unknown};
  }

  static Future<void> save(String uid, Map<String, int> summary) async {
    final encoded = jsonEncode(summary);
    var hiveSaved = false;
    try {
      final box = await _box();
      await box.put(key(uid), encoded);
      hiveSaved = box.get(key(uid)) == encoded;
    } catch (_) {
      // A small summary can still be persisted in preferences.
    }
    if (hiveSaved) {
      // Remove a newer-fallback override only after the primary write succeeds.
      // If preferences are not writable, verify that read still sees the new data.
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove(_fallbackKey(uid));
        await prefs.remove(key(uid));
      } catch (_) {}
    } else {
      final prefs = await SharedPreferences.getInstance();
      if (!await prefs.setString(_fallbackKey(uid), encoded)) {
        throw StateError('Could not save summary to device storage.');
      }
    }
    final saved = await read(uid);
    if (saved == null || summary.entries.any((e) => saved[e.key] != e.value)) {
      throw StateError('Could not verify saved Timeline summary.');
    }
    _changes.add((uid: uid, summary: Map<String, int>.unmodifiable(saved)));
  }

  static Future<void> clear(String uid) async {
    // Remove both versions so an older summary cannot reappear.
    final prefs = await SharedPreferences.getInstance();
    // Delete the primary copy before removing a newer fallback. Do not
    // report successful deletion if an inaccessible primary copy may remain.
    final box = await _box();
    await box.delete(key(uid));
    for (final storageKey in [key(uid), _fallbackKey(uid)]) {
      if (prefs.containsKey(storageKey) && !await prefs.remove(storageKey)) {
        throw StateError('Could not clear saved summary.');
      }
    }
    _changes.add((uid: uid, summary: null));
  }
}

