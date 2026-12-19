import '../shared/shared_plan_fields.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/constants/activity_presentation.dart';
import '../../services/quest_service.dart';
import '../shared/quest_guide_panel.dart';
import '../vault/lore_vault_screen.dart';
import 'complete_quest_screen.dart';

Future<void> openQuestDetails(BuildContext context, String questId) async {
  await Navigator.of(context).push<void>(MaterialPageRoute(
    builder: (_) => QuestDetailScreen(questId: questId),
  ));
}

Future<void> openSharedCanon(BuildContext context, String questId) async {
  try {
    final quest = (await QuestService().questsRef.doc(questId)
      .get(const GetOptions(source: Source.server))).data();
    if (!context.mounted) return;
    if (quest == null || quest['status'] != 'active') {
      await openQuestDetails(context, questId);
      return;
    }
    await Navigator.of(context).push<bool>(MaterialPageRoute(
      builder: (_) => CompleteQuestScreen(questId: questId, quest: quest),
    ));
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open Canon. Your quest may have been saved.')));
    }
  }
}

class QuestDetailScreen extends StatefulWidget {
  final String questId;
  const QuestDetailScreen({super.key, required this.questId});

  @override
  State<QuestDetailScreen> createState() => _QuestDetailScreenState();
}

class _QuestDetailScreenState extends State<QuestDetailScreen> {
  late final _service = QuestService();
  late final _stream = _service.questsRef.doc(widget.questId).snapshots();
  bool _deleting = false;

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Drop this quest?'),
        content: const Text('Remove this quest from your list?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Keep it')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Remove')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _deleting = true);
    try {
      await _service.deleteQuest(widget.questId);
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() => _deleting = false);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not remove quest.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Quest details')),
    body: SafeArea(child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _stream,
      builder: (context, snapshot) {
        if (snapshot.hasError) return const Center(child: Text('Could not load quest.'));
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final quest = snapshot.data!.data();
        if (quest == null) return const Center(child: Text('Quest not found.'));
        final theme = Theme.of(context);
        final source = quest['source']?.toString();
        final active = quest['status'] == 'active';
        final completed = quest['status'] == 'completed';
        final scheduled = quest['scheduledAt'];
        final date = scheduled is Timestamp ? scheduled.toDate().toLocal() : null;
        final endStamp = quest['endsAt'];
        final end = endStamp is Timestamp ? endStamp.toDate().toLocal() : null;
        final unlock = end ?? date;
        final upcoming = active && unlock != null && DateTime.now().isBefore(unlock);
        final people = (quest['people'] as num?)?.toInt() ?? 1;
        final sourceLabel = switch (source) {
          'dayDrop' => 'DayDrop',
          'miniDrop' => 'MiniDrop',
          'outside' => 'The Outside',
          'sharedLore' => 'SharedLore',
          _ => 'My Quest Gueh',
        };
        return Center(child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: ListView(padding: const EdgeInsets.all(22), children: [
            Text(sourceLabel, style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.primary)),
            const SizedBox(height: 8),
            Text(dayloDataTitle(quest), style: theme.textTheme.headlineLarge),
            const SizedBox(height: 8),
            Text(completed ? '✓ Completed' : upcoming ? 'Upcoming' : active ? 'In progress' : 'Unavailable',
              style: theme.textTheme.labelMedium),
            const SizedBox(height: 18),
            if ((quest['description']?.toString() ?? '').isNotEmpty)
              Text(quest['description'].toString(), style: theme.textTheme.bodyMedium),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: [
              Chip(label: Text('$people ${people == 1 ? "person" : "people"}')),
              if (quest['duration'] != null) Chip(label: Text(quest['duration'].toString())),
              if (quest['minCost'] != null) Chip(label: Text(dayloDataPrice(quest))),
            ]),
            if ((quest['plannedLocation']?.toString() ?? '').isNotEmpty)
              ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.place_outlined),
                title: Text(quest['plannedLocation'].toString())),
            if (date != null)
              ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.event_outlined),
                title: Text(sharedScheduleLabel(context, date, end))),
            if (quest['plannedFriends'] is Map && (quest['plannedFriends'] as Map).isNotEmpty)
              Text('Going with: ${(quest['plannedFriends'] as Map).values.map((v) => '@$v').join(', ')}'),
            if (active && quest['activityId'] != null) ...[
              const SizedBox(height: 12),
              QuestGuidePanel(activityId: quest['activityId'].toString(),
                mapsQuery: quest['mapsQuery']?.toString() ?? '', people: people),
            ],
            const SizedBox(height: 20),
            if (active) ...[
              ElevatedButton.icon(
                onPressed: upcoming || _deleting ? null : () async {
                  await Navigator.of(context).push<bool>(MaterialPageRoute(
                    builder: (_) => CompleteQuestScreen(questId: widget.questId, quest: quest),
                  ));
                },
                icon: const Icon(Icons.add_a_photo_outlined),
                label: Text(upcoming ? 'Available after scheduled time' : 'Make it Canon'),
              ),
              if (source != 'dayDrop' && source != 'miniDrop')
                TextButton(onPressed: _deleting ? null : _delete, child: const Text('Remove quest')),
            ],
            if (completed) ElevatedButton.icon(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => LoreCardScreen(canonId: quest['canonId']?.toString() ?? widget.questId),
              )),
              icon: const Icon(Icons.auto_awesome), label: const Text('View Canon Event'),
            ),
          ]),
        ));
      },
    )),
  );
}
