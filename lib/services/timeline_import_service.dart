import 'dart:convert';
import 'package:flutter/foundation.dart' show compute;

import 'package:file_selector/file_selector.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';

class TimelineImportService {
  static String key(String uid) => 'daylo_timeline_summary_$uid';
  static const _maxBytes = 25 * 1024 * 1024;
  static const boxName = 'daylo_timeline_summaries';

  static Future<Box<String>> _box() async {
    if (Hive.isBoxOpen(boxName)) {
      return Hive.box<String>(boxName);
    }
    await Hive.initFlutter();
    return Hive.openBox<String>(boxName);
  }

  static Future<Map<String, int>?> read(String uid) async {
    String? raw;
    var hiveUnavailable = false;
    try {
      raw = (await _box()).get(key(uid));
    } catch (_) {
      hiveUnavailable = true;
      // Older installations can still read their previous local summary.
    }
    if (raw == null) {
      final prefs = await SharedPreferences.getInstance();
      raw = prefs.getString(key(uid));
    }
    if (raw == null) {
      if (hiveUnavailable) {
        throw StateError('Could not open local Timeline storage.');
      }
      return null;
    }
    final value = jsonDecode(raw) as Map<String, dynamic>;
    return {
      'visits': value['visits'] as int,
      'places': value['places'] as int,
      'unidentified': value['unidentified'] as int,
    };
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
    final box = await _box();
    final encoded = jsonEncode(summary);
    await box.put(key(uid), encoded);
    if (box.get(key(uid)) != encoded) {
      throw StateError('Could not save summary to device storage.');
    }
    // The new copy is saved. Removing the outdated legacy copy is best effort.
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(key(uid));
    } catch (_) {
      // Never report a successful Hive write as failed due to legacy cleanup.
    }
  }

  static Future<void> clear(String uid) async {
    // Remove both versions so an older summary cannot reappear.
    final prefs = await SharedPreferences.getInstance();
    if (prefs.containsKey(key(uid)) && !await prefs.remove(key(uid))) {
      throw StateError('Could not clear legacy summary.');
    }
    final box = await _box();
    await box.delete(key(uid));
  }
}

