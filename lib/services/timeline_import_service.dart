import 'dart:convert';
import 'package:flutter/foundation.dart' show compute;

import 'package:file_selector/file_selector.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TimelineImportService {
  static String key(String uid) => 'daylo_timeline_summary_$uid';
  static const _maxBytes = 25 * 1024 * 1024;
  static Future<Map<String, int>?> read(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key(uid));
    if (raw == null) {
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
        const XTypeGroup(label: 'Timeline JSON', extensions: ['json']),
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
    final decoded = jsonDecode(utf8.decode(bytes).replaceFirst(RegExp(r'^\uFEFF'), ''));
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
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.setString(key(uid), jsonEncode(summary))) {
      throw StateError('Could not save summary.');
    }
  }

  static Future<void> clear(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.remove(key(uid))) {
      throw StateError('Could not clear summary.');
    }
  }
}
