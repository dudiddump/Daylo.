import 'package:material_ui/material_ui.dart';
import '../../services/offline_plan.dart';

class OfflinePlanPicker extends StatelessWidget {
  final OfflinePlan plan;
  final ValueChanged<OfflinePlan> onChanged;
  const OfflinePlanPicker({super.key, required this.plan, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final type = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('What do you want more of?', style: type.titleMedium),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 6, children: [
          for (final item in OfflinePlan.focuses.entries)
            ChoiceChip(label: Text(item.value), selected: plan.focus == item.key,
              onSelected: (_) => onChanged(OfflinePlan(focus: item.key, barrier: plan.barrier, goal: plan.goal))),
        ]),
        const SizedBox(height: 20),
        Text("What's stopping you?", style: type.titleMedium),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 6, children: [
          for (final item in OfflinePlan.barriers.entries)
            ChoiceChip(label: Text(item.value), selected: plan.barrier == item.key,
              onSelected: (_) => onChanged(OfflinePlan(focus: plan.focus, barrier: item.key, goal: plan.goal))),
        ]),
        const SizedBox(height: 20),
        Text('How many offline quests this week?', style: type.titleMedium),
        const SizedBox(height: 8),
        Wrap(spacing: 8, children: [
          for (final goal in OfflinePlan.goals)
            ChoiceChip(label: Text('$goal ${goal == 1 ? "quest" : "quests"}'),
              selected: plan.goal == goal,
              onSelected: (_) => onChanged(OfflinePlan(focus: plan.focus, barrier: plan.barrier, goal: goal))),
        ]),
        const SizedBox(height: 12),
        Text('Start small. Change your goal anytime in The Plot. Preferences stay on this device.',
          style: type.bodySmall),
      ],
    );
  }
}
