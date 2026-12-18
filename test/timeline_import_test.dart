import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:daylo/services/timeline_import_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('saved Timeline summary can be read back', () async {
    SharedPreferences.setMockInitialValues({});
    const summary = {'visits': 724, 'places': 316, 'unidentified': 0};
    await TimelineImportService.save('test-user', summary);
    expect(await TimelineImportService.read('test-user'), summary);
    expect(await TimelineImportService.read('another-user'), isNull);
  });
  test('malformed JSON produces a readable format error', () {
    expect(() => TimelineImportService.parseTimeline(utf8.encode('{')),
      throwsFormatException);
  });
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

