import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:daylo/core/constants/activity_catalog.dart';
import 'package:daylo/core/constants/activity_presentation.dart';
import 'package:daylo/core/constants/quest_guides.dart';
import 'package:daylo/services/gamification_service.dart';
import 'package:daylo/services/geoapify_places_service.dart';

void main() {
  test('new adventures have unique IDs, price estimates, guides and matching party sizes', () {
    final all = ActivityCatalog.activities;
    expect(all.map((a) => a.id).toSet().length, all.length);
    const newIds = ['nature_05', 'nature_06', 'nature_07', 'nature_08', 'travel_04', 'travel_05', 'sports_04', 'nature_09', 'travel_06', 'social_04'];
    for (final id in newIds) {
      final activity = all.singleWhere((a) => a.id == id);
      expect(activity.maxDurationMinutes, isNotNull);
      expect(activity.minCost, greaterThanOrEqualTo(0));
      expect(activity.maxCost, greaterThanOrEqualTo(activity.minCost));
      expect(dayloActivityEmojis.containsKey(id), isTrue);
      final guide = questGuides[id]!;
      expect(guide.steps, isNotEmpty);
      if (guide.minimumPeople > 1) {
        expect(activity.companions, isNot(contains('solo')));
      }
    }
    expect(dayloPlaceCategories['nature_05'], 'beach');
    expect(dayloPlaceCategories['nature_06'], 'beach');
    expect(dayloPlaceCategories['travel_04'], 'camping.camp_site');
    expect(dayloMatchesBudget('social_04', 0, 0, 'free'), isTrue);
  });

  test('areas outside Jakarta retain their own search center', () {
    expect(dayloAreaCenter('Denpasar'), isNot(dayloAreaCenter('All Jakarta')));
    expect(dayloAreaCenter('unknown city'), isNull);
    const place = DayloPlace(
      name: 'Test area', address: 'Test area, Indonesia',
      id: 'test-area', lat: -7.5, lon: 108.5,
    );
    final area = rememberDayloArea(place);
    expect(dayloAreaCenter(area), (108.5, -7.5));
    expect(dayloAreaLabel(area), 'Test area, Indonesia');
    expect(dayloAreaRadius(area), 25000);
  });

  test('quest reward preview and earned points follow the same schedule', () {
    const rewards = {'dayDrop': 30, 'miniDrop': 10, 'personal': 20,
      'outside': 20, 'sharedLore': 40};
    final now = DateTime(2026, 12, 21, 12);
    final completed = <Map<String, dynamic>>[];
    for (final entry in rewards.entries) {
      expect(GameStats.pointsForSource(entry.key), entry.value);
      expect(GameStats.earnedPoints({'source': entry.key, 'status': 'active'}, now), 0);
      final quest = <String, dynamic>{'source': entry.key, 'status': 'completed',
        'completedAt': Timestamp.fromDate(now)};
      completed.add(quest);
      expect(GameStats.earnedPoints(quest, now), entry.value);
    }
    expect(GameStats.fromQuests(completed, now).points, 120);
    expect(GameStats.earnedPoints({'source': 'outside', 'status': 'completed'}, now), 0);
    expect(GameStats.earnedPoints({'source': 'unknown', 'status': 'completed',
      'completedAt': Timestamp.fromDate(now)}, now), 0);
  });
}
