import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class GameStats {
  final int points,
      count,
      streak,
      longestStreak,
      dailyCount,
      outsideCount,
      personalCount,
      sharedCount;
  final int? lastActiveDay;
  const GameStats({
    this.lastActiveDay,
    this.points = 0,
    this.count = 0,
    this.streak = 0,
    this.longestStreak = 0,
    this.dailyCount = 0,
    this.outsideCount = 0,
    this.personalCount = 0,
    this.sharedCount = 0,
  });
  int get level => points ~/ 100 + 1;
  int get progress => points % 100;
  String get era => level >= 10
      ? 'Main Character'
      : level >= 7
      ? 'The Legend'
      : level >= 5
      ? 'The Adventurer'
      : level >= 3
      ? 'The Wanderer'
      : level >= 2
      ? 'The Explorer'
      : 'The Beginning';

  /// One reward schedule for stats, quest details and the quest cards.
  static int pointsForSource(Object? source) => switch (source) {
    'miniDrop' => 10,
    'dayDrop' => 30,
    'outside' || 'personal' => 20,
    'sharedLore' => 40,
    _ => 0,
  };

  static int earnedPoints(Map<String, dynamic> quest, DateTime now) {
    final stamp = quest['completedAt'];
    if (quest['status'] != 'completed' || stamp is! Timestamp) return 0;
    if (dayNumber(stamp.toDate()) > dayNumber(now)) return 0;
    return pointsForSource(quest['source']);
  }

  static DateTime weekStart(DateTime date) {
    final local = date.toLocal();
    return DateTime(local.year, local.month, local.day - local.weekday + 1);
  }

  static int weeklyCount(Iterable<Map<String, dynamic>> quests, DateTime now) {
    final start = dayNumber(weekStart(now));
    final today = dayNumber(now);
    return quests.where((q) {
      final stamp = q['completedAt'];
      if (q['status'] != 'completed' || stamp is! Timestamp || stamp.toDate().isAfter(now)) return false;
      final day = dayNumber(stamp.toDate());
      return day >= start && day <= today;
    }).length;
  }

  static int? visibleStreak(Map<String, dynamic> identity, DateTime now) {
    final streak = identity['streak'];
    if (streak is! int) return null;
    final lastDay = identity['lastActiveDay'];
    if (streak == 0) return 0;
    if (lastDay is! int) return null;
    return dayNumber(now) - lastDay > 1 ? 0 : streak;
  }

  static int dayNumber(DateTime date) {
    final local = date.toLocal();
    return DateTime.utc(
          local.year,
          local.month,
          local.day,
        ).millisecondsSinceEpoch ~/
        86400000;
  }

  factory GameStats.fromQuests(
    Iterable<Map<String, dynamic>> quests,
    DateTime now,
  ) {
    int points = 0, count = 0, daily = 0, outside = 0, personal = 0, shared = 0;
    final days = <int>{};
    final today = dayNumber(now);
    for (final quest in quests) {
      final reward = earnedPoints(quest, now);
      if (reward == 0) continue;
      points += reward;
      final stamp = quest['completedAt'] as Timestamp;
      final day = dayNumber(stamp.toDate());
      switch (quest['source']) {
        case 'dayDrop':
          daily++;
          break;
        case 'outside':
          outside++;
          break;
        case 'personal':
          personal++;
          break;
        case 'sharedLore':
          shared++;
          break;
      }
      count++;
      days.add(day);
    }
    final sorted = days.toList()..sort();
    int longest = 0, run = 0;
    int? previous;
    for (final day in sorted) {
      run = previous != null && day == previous + 1 ? run + 1 : 1;
      if (run > longest) longest = run;
      previous = day;
    }
    int current = 0;
    int cursor = days.contains(today) ? today : today - 1;
    while (days.contains(cursor)) {
      current++;
      cursor--;
    }
    return GameStats(
      points: points,
      count: count,
      streak: current,
      lastActiveDay: sorted.isEmpty ? null : sorted.last,
      longestStreak: longest,
      dailyCount: daily,
      outsideCount: outside,
      personalCount: personal,
      sharedCount: shared,
    );
  }
}

class GamificationService {
  Stream<QuerySnapshot<Map<String, dynamic>>> watchCompletedQuests() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw StateError('User belum login.');
    return FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('quests')
        .where('status', isEqualTo: 'completed')
        .snapshots(includeMetadataChanges: true);
  }
}
