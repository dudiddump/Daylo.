import 'package:shared_preferences/shared_preferences.dart';

/// Per-account preferences, stored on this device without changing Firestore rules.
class OfflinePlan {
  final String focus;
  final String barrier;
  final int goal;
  const OfflinePlan({this.focus = 'explore', this.barrier = 'ideas', this.goal = 3});

  static const focuses = <String, String>{
    'explore': 'Try new things',
    'move': 'Move more',
    'connect': 'See my people',
    'unwind': 'Slow down',
  };
  static const barriers = <String, String>{
    'time': 'Not enough time',
    'budget': 'On a budget',
    'company': 'No one to go with',
    'ideas': 'No idea what to do',
  };
  static const goals = [1, 3, 5];

  Set<String> get preferredCategories => switch (focus) {
    'move' => {'sports', 'nature'},
    'connect' => {'social', 'food', 'entertainment'},
    'unwind' => {'wellness', 'creative', 'nature'},
    _ => {'art', 'travel', 'learning', 'photography', 'photo'},
  };
  String get prompt => switch (barrier) {
    'time' => 'Got 15 minutes? A small offline moment counts.',
    'budget' => 'No big spend needed. Find a free adventure.',
    'company' => 'Solo plans count, too.',
    _ => 'Pick one thing worth leaving your scroll for.',
  };
  int get initialMinutes => barrier == 'time' ? 30 : 0;
  String get initialBudget => barrier == 'budget' ? 'free' : 'any';

  static Future<OfflinePlan> load(String uid) async {
    final p = await SharedPreferences.getInstance();
    final focus = p.getString('daylo_focus_$uid');
    final barrier = p.getString('daylo_barrier_$uid');
    final goal = p.getInt('daylo_weekly_goal_$uid');
    return OfflinePlan(
      focus: focuses.containsKey(focus) ? focus! : 'explore',
      barrier: barriers.containsKey(barrier) ? barrier! : 'ideas',
      goal: goals.contains(goal) ? goal! : 3,
    );
  }

  Future<void> save(String uid) async {
    final p = await SharedPreferences.getInstance();
    final results = await Future.wait([
      p.setString('daylo_focus_$uid', focus),
      p.setString('daylo_barrier_$uid', barrier),
      p.setInt('daylo_weekly_goal_$uid', goal),
    ]);
    if (results.contains(false)) throw StateError('Could not save offline plan.');
  }

  static Future<void> clear(String uid) async {
    final p = await SharedPreferences.getInstance();
    for (final key in ['daylo_focus_$uid', 'daylo_barrier_$uid', 'daylo_weekly_goal_$uid']) {
      if (!await p.remove(key)) throw StateError('Could not clear offline plan.');
    }
  }
}
