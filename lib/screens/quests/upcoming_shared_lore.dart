import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/social_service.dart';
import '../../services/group_lore_service.dart';
import '../friends/cast_screen.dart';
import '../friends/group_lore_screen.dart';

/// Accepted plans appear here without creating a second quest or awarding LP.
/// Actual quest creation still requires every participant's confirmation.
class UpcomingSharedLore extends StatefulWidget {
  final Set<String> savedQuestIds;
  const UpcomingSharedLore({super.key, required this.savedQuestIds});

  @override
  State<UpcomingSharedLore> createState() => _UpcomingSharedLoreState();
}

class _UpcomingSharedLoreState extends State<UpcomingSharedLore> {
  late final _duo = SocialService().watchPlans();
  late final _group = GroupLoreService().watchPlans();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Widget _list(AsyncSnapshot<QuerySnapshot<Map<String, dynamic>>> snapshot, bool group) {
    if (snapshot.hasError) return const Text('Could not load SharedLore plans.');
    if (!snapshot.hasData) return const SizedBox.shrink();
    final docs = snapshot.data!.docs.where((doc) {
      if (widget.savedQuestIds.contains('shared_${doc.id}')) return false;
      final p = doc.data();
      if (group) {
        final members = (p['members'] as List?) ?? const [];
        final accepted = (p['accepted'] as List?) ?? const [];
        return p['status'] == 'open' && members.isNotEmpty &&
            accepted.toSet().containsAll(members);
      }
      return p['status'] == 'accepted';
    }).toList();
    if (docs.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(group ? 'Group SharedLore' : 'SharedLore',
          style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        for (final doc in docs) _tile(doc.data(), group),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _tile(Map<String, dynamic> plan, bool group) {
    final stamp = plan['scheduledAt'];
    final date = stamp is Timestamp ? stamp.toDate().toLocal() : null;
    final locked = date == null || DateTime.now().isBefore(date);
    final label = date == null ? 'Schedule unavailable' :
        '${MaterialLocalizations.of(context).formatFullDate(date)} · ${TimeOfDay.fromDateTime(date).format(context)}';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(plan['title']?.toString() ?? 'SharedLore',
              style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(label),
            if ((plan['location']?.toString() ?? '').isNotEmpty)
              Text(plan['location'].toString()),
            const SizedBox(height: 8),
            Text(locked ? 'Upcoming · Canon locked' : 'Confirm attendance with your friends first.'),
            TextButton.icon(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => group ? const GroupLoreScreen() : const CastScreen(showPlans: true),
              )),
              icon: const Icon(Icons.event_outlined),
              label: const Text('View SharedLore plan'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _duo, builder: (_, snapshot) => _list(snapshot, false)),
      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _group, builder: (_, snapshot) => _list(snapshot, true)),
    ],
  );
}
