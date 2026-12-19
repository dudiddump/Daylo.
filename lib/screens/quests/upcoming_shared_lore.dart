import '../../services/shared_lore_state.dart';
import '../shared/shared_plan_fields.dart';
import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/social_service.dart';
import '../../services/group_lore_service.dart';
import '../friends/cast_screen.dart';
import '../friends/group_lore_screen.dart';

/// Pending and accepted plans appear here without creating a second quest or awarding LP.
/// Actual quest creation still requires every participant's confirmation.
class UpcomingSharedLore extends StatefulWidget {
  final Set<String> savedQuestIds;
  const UpcomingSharedLore({super.key, required this.savedQuestIds});

  @override
  State<UpcomingSharedLore> createState() => _UpcomingSharedLoreState();
}

class _UpcomingSharedLoreState extends State<UpcomingSharedLore> {
  late final _duo = SocialService().watchPlans();
  late final _groupService = GroupLoreService();
  late final _group = _groupService.watchPlans();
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
      if (group && p['attendees'] is List && !sharedLoreAttendees(p).contains(_groupService.uid)) return false;
      return group ? p['status'] == 'open' :
          p['status'] == 'pending' || p['status'] == 'accepted';
    }).toList();
    if (docs.isEmpty) return const SizedBox.shrink();
    docs.sort((a, b) {
      final x = a.data()['scheduledAt'];
      final y = b.data()['scheduledAt'];
      if (x is Timestamp && y is Timestamp) return x.toDate().compareTo(y.toDate());
      return x is Timestamp ? -1 : y is Timestamp ? 1 : 0;
    });
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(group ? 'Group plans' : 'Duo plans',
          style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        for (final doc in docs) _tile(doc.id, doc.data(), group),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _tile(String id, Map<String, dynamic> plan, bool group) {
    final stamp = plan['scheduledAt'];
    final date = stamp is Timestamp ? stamp.toDate().toLocal() : null;
    final end = sharedLoreEnd(plan)?.toLocal();
    final locked = !sharedLoreEnded(plan, DateTime.now());
    final accepted = (plan['accepted'] as List?) ?? const [];
    final proposed = group && plan['attendees'] is List;
    final pending = group ? !proposed && accepted.length < 2 : plan['status'] == 'pending';
    final confirmed = group ? groupLoreComplete(plan)
        : plan['senderDone'] == true && plan['receiverDone'] == true;
    final confirming = group ? proposed : plan['senderDone'] == true || plan['receiverDone'] == true;
    final label = date == null ? 'Schedule unavailable' :
        sharedScheduleLabel(context, date, plan['endsAt'] == null ? null : end);
    final status = pending ? 'Waiting for acceptance' : locked ? 'Upcoming · Canon locked'
        : confirmed ? 'Completed · Make it Canon'
        : confirming ? 'Awaiting attendance confirmation' : 'Ready to set complete';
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
            Text(status),
            TextButton.icon(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => group ? GroupLoreScreen(viewPlanId: id) : CastScreen(showPlans: true, viewPlanId: id),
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

