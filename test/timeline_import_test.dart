import 'dart:convert';
import 'dart:io';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:daylo/services/timeline_import_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory temp;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    temp = await Directory.systemTemp.createTemp('daylo_timeline_test');
    Hive.init(temp.path);
    await Hive.openBox<String>(TimelineImportService.boxName);
  });
  tearDown(() async {
    await Hive.close();
    await temp.delete(recursive: true);
  });

  test('saved Timeline summary can be read back', () async {
    const summary = {'visits': 724, 'places': 316, 'unidentified': 0};
    await TimelineImportService.save('test-user', summary);
    expect(await TimelineImportService.read('test-user'), summary);
    expect(await TimelineImportService.read('another-user'), isNull);
    await TimelineImportService.save('test-user', summary);
    await Hive.box<String>(TimelineImportService.boxName).close();
    await Hive.openBox<String>(TimelineImportService.boxName);
    expect(await TimelineImportService.read('test-user'), summary);
  });
  test('legacy summary is readable and new imports replace it', () async {
    const uid = 'legacy-user';
    const old = {'visits': 724, 'places': 316, 'unidentified': 0};
    const updated = {'visits': 725, 'places': 317, 'unidentified': 0};
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(TimelineImportService.key(uid), jsonEncode(old));
    expect(await TimelineImportService.read(uid), old);
    await TimelineImportService.save(uid, updated);
    expect(await TimelineImportService.read(uid), updated);
    expect(prefs.containsKey(TimelineImportService.key(uid)), isFalse);
    // Clearing removes both copies, even if a legacy value still exists.
    await prefs.setString(TimelineImportService.key(uid), jsonEncode(old));
    await TimelineImportService.clear(uid);
    expect(await TimelineImportService.read(uid), isNull);
  });
  test('same-account views receive saved and cleared counts immediately', () async {
    const summary = {'visits': 724, 'places': 316, 'unidentified': 0};
    final updates = TimelineImportService.changes('test-user').take(2).toList();
    await TimelineImportService.save('somebody-else', summary);
    await TimelineImportService.save('test-user', summary);
    await TimelineImportService.clear('test-user');
    expect(await updates, [summary, null]);
  });

  test('a verified fallback can supersede an older Hive summary', () async {
    const uid = 'fallback-user';
    const old = {'visits': 1, 'places': 1, 'unidentified': 0};
    const latest = {'visits': 724, 'places': 316, 'unidentified': 0};
    await TimelineImportService.save(uid, old);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('${TimelineImportService.key(uid)}_fallback', jsonEncode(latest));
    expect(await TimelineImportService.read(uid), latest);
    await TimelineImportService.clear(uid);
    expect(await TimelineImportService.read(uid), isNull);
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

