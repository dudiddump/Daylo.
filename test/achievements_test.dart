import 'package:flutter_test/flutter_test.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:daylo/screens/home/plot_screen.dart';
import 'package:daylo/services/gamification_service.dart';
import 'package:daylo/services/offline_plan.dart';

void main() {
  test('all six original achievements are restored with original thresholds', () {
    final plot = PlotScreen(profile: const {}, onExplore: () {}, onQuests: () {},
      onFriends: () {}, plan: const OfflinePlan(), onEditPlan: () {});
    final items = plot.achievementItems(const GameStats(
      count: 10, outsideCount: 5, longestStreak: 3, points: 400, dailyCount: 2,
    ));
    expect(items.map((item) => item.goal), [1, 5, 3, 10, 5, 500]);
    expect(items.where((item) => item.current >= item.goal).length, 4);
    expect(items.where((item) => item.current < item.goal).map((item) => item.title),
      ['Daily Devotee', 'Main Character']);
  });
  test('friend streak expires without requiring the friend to sign in again', () {
    final now = DateTime(2026, 12, 21, 12);
    final stats = GameStats.fromQuests([
      {'source': 'personal', 'status': 'completed',
        'completedAt': Timestamp.fromDate(DateTime(2026, 12, 20, 12))},
      {'source': 'dayDrop', 'status': 'completed',
        'completedAt': Timestamp.fromDate(DateTime(2026, 12, 21, 10))},
    ], now);
    expect(stats.points, 50);
    expect(stats.count, 2);
    expect(stats.streak, 2);
    final identity = {'streak': stats.streak, 'lastActiveDay': stats.lastActiveDay};
    expect(GameStats.visibleStreak(identity, now), 2);
    expect(GameStats.visibleStreak(identity, DateTime(2026, 12, 22)), 2);
    expect(GameStats.visibleStreak(identity, DateTime(2026, 12, 23)), 0);
    expect(GameStats.visibleStreak({}, now), isNull);
  });
}
