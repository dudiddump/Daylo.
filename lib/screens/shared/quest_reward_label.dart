import 'package:material_ui/material_ui.dart';
import '../../services/gamification_service.dart';

/// Rewards reflect the same completed records used by Your Era.
class QuestRewardLabel extends StatelessWidget {
  final Map<String, dynamic> quest;
  final bool compact;
  const QuestRewardLabel({super.key, required this.quest, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final potential = GameStats.pointsForSource(quest['source']);
    if (potential == 0) return const SizedBox.shrink();
    final status = quest['status'];
    final earned = GameStats.earnedPoints(quest, DateTime.now());
    if (status != 'active' && status != 'completed') {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    final label = status == 'active'
        ? (compact ? '+$potential LP reward' : '+$potential LorePoints setelah Make it Canon')
        : earned > 0
            ? (compact ? '+$earned LP didapat' : '+$earned LorePoints didapat')
            : 'Reward belum tersinkron';
    final style = (compact ? theme.textTheme.labelSmall : theme.textTheme.labelLarge)
        ?.copyWith(fontWeight: FontWeight.w700, color: theme.colorScheme.primary);
    return Text(label, style: style, maxLines: compact ? 1 : null,
      overflow: compact ? TextOverflow.ellipsis : null);
  }
}
