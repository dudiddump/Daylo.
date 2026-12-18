import 'package:flutter_test/flutter_test.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:daylo/core/constants/activity_catalog.dart';
import 'package:daylo/services/gamification_service.dart';
import 'package:daylo/services/offline_plan.dart';

void main() {
  test('Every catalog entry has a valid duration', () {
    for (final activity in ActivityCatalog.activities) {
      expect(activity.maxDurationMinutes, isNotNull, reason: activity.id);
    }
  });

  test('15 minute filter has free adventures and excludes long ranges', () {
    final short = ActivityCatalog.activities.where((a) => a.fitsMinutes(15)).toList();
    expect(short.map((a) => a.id), containsAll(['nature_04', 'creative_04', 'photo_04']));
    expect(short.every((a) => a.maxDurationMinutes! <= 15), isTrue);
    final picnic = ActivityCatalog.activities.firstWhere((a) => a.id == 'nature_01');
    expect(picnic.fitsMinutes(60), isFalse);
    expect(picnic.fitsMinutes(120), isTrue);
  });

  test('Weekly goal counts completed quests from Monday through today', () {
    final now = DateTime(2026, 12, 18, 12); // Friday
    Map<String, dynamic> quest(DateTime date, [String status = 'completed']) =>
      {'status': status, 'completedAt': Timestamp.fromDate(date)};
    expect(GameStats.weekStart(now), DateTime(2026, 12, 14));
    expect(GameStats.weeklyCount([
      quest(DateTime(2026, 12, 13)),
      quest(DateTime(2026, 12, 14)),
      quest(DateTime(2026, 12, 18)),
      quest(DateTime(2026, 12, 19)),
      quest(DateTime(2026, 12, 16), 'active'),
    ], now), 2);
  });

  test('Offline preferences influence time, budget and focus', () {
    expect(const OfflinePlan(barrier: 'time').initialMinutes, 30);
    expect(const OfflinePlan(barrier: 'budget').initialBudget, 'free');
    expect(const OfflinePlan(focus: 'move').preferredCategories, contains('sports'));
  });
}
