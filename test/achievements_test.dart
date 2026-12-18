import 'package:flutter_test/flutter_test.dart';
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
}
