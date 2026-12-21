import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:daylo/services/shared_lore_state.dart';
import 'package:daylo/screens/shared/shared_plan_fields.dart';

void main() {
  final start = DateTime(2026, 12, 19, 17);
  final end = start.add(const Duration(hours: 2));
  Map<String, dynamic> plan() => {
    'members': ['a', 'b', 'c', 'd'],
    'accepted': ['a', 'b', 'c'],
    'done': <String>[],
    'scheduledAt': Timestamp.fromDate(start),
    'endsAt': Timestamp.fromDate(end),
  };

  test('new plans unlock at end time; legacy plans use start', () {
    final p = plan();
    expect(sharedLoreEnded(p, start), isFalse);
    expect(sharedLoreEnded(p, end), isTrue);
    p.remove('endsAt');
    expect(sharedLoreEnded(p, start), isTrue);
  });

  test('end time can cross midnight but cannot equal the start', () {
    final startAtNight = DateTime(2026, 12, 19, 23, 30);
    expect(sharedEndFromClock(startAtNight, 1, 0), DateTime(2026, 12, 20, 1));
    expect(sharedEndFromClock(startAtNight, 23, 30), isNull);
  });

  test('attendance is limited to accepted members and includes the proposer', () {
    final p = plan();
    expect(validAttendanceProposal(p, 'a', ['a', 'b']), isTrue);
    expect(validAttendanceProposal(p, 'a', ['a']), isFalse);
    expect(validAttendanceProposal(p, 'a', ['a', 'd']), isFalse);
    expect(validAttendanceProposal(p, 'a', ['b', 'c']), isFalse);
    expect(validAttendanceProposal(p, 'a', ['a', 'a', 'b']), isFalse);
    p['done'] = ['c'];
    expect(validAttendanceProposal(p, 'a', ['a', 'b']), isFalse);
  });

  test('only selected attendees must confirm, absent members cannot claim', () {
    final p = plan();
    p['attendees'] = ['a', 'b'];
    p['done'] = ['a'];
    expect(groupLoreComplete(p), isFalse);
    expect(sharedLoreAttendees(p), isNot(contains('c')));
    expect(validAttendanceProposal(p, 'a', ['a', 'c']), isFalse);
    p['done'] = ['a', 'b'];
    expect(groupLoreComplete(p), isTrue);
  });

  test('legacy group confirmations still work', () {
    final p = plan();
    p.remove('endsAt');
    p['done'] = ['a', 'b', 'c', 'd'];
    expect(groupLoreComplete(p), isTrue);
  });
  testWidgets('schedule shows date, start and end before choosing anything', (tester) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(
      body: SharedScheduleFields(start: null, end: null, onChanged: (_, _) {}),
    )));
    expect(find.text('Pilih tanggal'), findsOneWidget);
    expect(find.text('Mulai'), findsOneWidget);
    expect(find.text('Selesai'), findsOneWidget);
    expect(find.text('Pilih jam'), findsNWidgets(2));
  });
}
