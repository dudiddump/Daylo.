import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:daylo/services/timeline_import_service.dart';

void main() {
  test('Semantic visits deduplicate IDs and retain unidentified count', () {
    final bytes = utf8.encode(jsonEncode({'semanticSegments': [
      {'visit': {'topCandidate': {'placeId': 'a'}}},
      {'visit': {'topCandidate': {'placeId': 'a'}}},
      {'visit': {}},
      {'activity': {}},
    ]}));
    expect(TimelineImportService.parseTimeline(bytes),
      {'visits': 3, 'places': 1, 'unidentified': 1});
  });
  test('Rejects unsupported GPS format', () {
    expect(() => TimelineImportService.parseTimeline(utf8.encode('{"locations":[]}')),
      throwsFormatException);
  });
}
