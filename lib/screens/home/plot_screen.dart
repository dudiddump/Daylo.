import 'plot_summary.dart';

import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../providers/theme_provider.dart';
import '../../services/gamification_service.dart';
import '../../services/offline_plan.dart';
import '../recap/day_recap_screen.dart';

class PlotScreen extends StatelessWidget {
  final Map<String, dynamic> profile;
  final VoidCallback onExplore, onQuests, onFriends;
  final GameStats? stats;
  final bool statsError;
  final bool dailyCompleted;
  final OfflinePlan plan;
  final int? weeklyCount;
  final VoidCallback onEditPlan;
  const PlotScreen({
    super.key,
    required this.profile,
    required this.onExplore,
    required this.onQuests,
    required this.onFriends,
    this.stats,
    this.statsError = false,
    this.dailyCompleted = false,
    required this.plan,
    this.weeklyCount,
    required this.onEditPlan,
  });
  Border cardBorder(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final cherry =
        context.watch<ThemeProvider>().currentTheme == DayloTheme.cherryCrush;
    return Border.all(
      color: cherry
          ? const Color(0xFFD84A73)
          : colors.onSurface.withValues(alpha: 0.1),
      width: cherry ? 1.4 : 1,
    );
  }

  Widget surface(BuildContext context, Widget child, {double padding = 18}) =>
      Container(
        padding: EdgeInsets.all(padding),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: cardBorder(context),
        ),
        child: child,
      );
  Widget stat(BuildContext context, IconData icon, int number, String label) {
    final colors = Theme.of(context).colorScheme;
    return Expanded(
      child: surface(
        context,
        Column(
          children: [
            Icon(icon, color: icon == Icons.local_fire_department_outlined && context.watch<ThemeProvider>().currentTheme != DayloTheme.monochrome ? colors.secondary : colors.primary, size: 20),
            const SizedBox(height: 10),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '$number',
                style: GoogleFonts.spaceMono(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: colors.onSurface,
                ),
              ),
            ),
            const SizedBox(height: 5),
            Text(
              label,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(fontSize: 10),
            ),
          ],
        ),
        padding: 12,
      ),
    );
  }

  Widget eraCard(BuildContext context, GameStats g) {
    final colors = Theme.of(context).colorScheme;
    final currentTheme = context.watch<ThemeProvider>().currentTheme;
    final accent = currentTheme == DayloTheme.monochrome ? colors.onPrimary : currentTheme == DayloTheme.cherryCrush ? colors.secondaryContainer : colors.secondary;
    final dark = currentTheme == DayloTheme.afterHours;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: dark ? colors.surface : colors.primary,
        border: dark ? Border.all(color: colors.primary.withValues(alpha: .35)) : null,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'YOUR ERA',
                style: GoogleFonts.spaceMono(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: dark ? colors.onSurface : colors.onPrimary,
                ),
              ),
              const Spacer(),
              Icon(Icons.auto_awesome, color: accent),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            g.era,
            style: GoogleFonts.sora(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: dark ? colors.onSurface : colors.onPrimary,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                'LEVEL ${g.level.toString().padLeft(2, '0')}',
                style: GoogleFonts.spaceMono(
                  fontSize: 11,
                  color: dark ? colors.onSurface : colors.onPrimary,
                ),
              ),
              const Spacer(),
              Text(
                '${g.progress} / 100 LP',
                style: GoogleFonts.spaceMono(
                  fontSize: 11,
                  color: dark ? colors.onSurface : colors.onPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: LinearProgressIndicator(
              value: g.progress / 100,
              minHeight: 6,
              color: accent,
              backgroundColor: (dark ? colors.onSurface : colors.onPrimary).withValues(alpha: 0.2),
            ),
          ),
        ],
      ),
    );
  }

  List<({String title, String description, IconData icon, int current, int goal})>
      achievementItems(GameStats g) => [
    (title: 'First Plot', description: 'Selesaikan quest pertama kamu.',
      icon: Icons.flag_outlined, current: g.count, goal: 1),
    (title: 'Explorer', description: 'Tuntasin 5 quest The Outside.',
      icon: Icons.explore_outlined, current: g.outsideCount, goal: 5),
    (title: 'On Fire', description: 'Raih streak 3 hari.',
      icon: Icons.local_fire_department_outlined, current: g.longestStreak, goal: 3),
    (title: 'Memory Maker', description: 'Kumpulin 10 Canon Events.',
      icon: Icons.camera_alt_outlined, current: g.count, goal: 10),
    (title: 'Daily Devotee', description: 'Tuntasin 5 DayDrop.',
      icon: Icons.auto_awesome, current: g.dailyCount, goal: 5),
    (title: 'Main Character', description: 'Kumpulin 500 LorePoints.',
      icon: Icons.emoji_events_outlined, current: g.points, goal: 500),
  ];

  Widget achievement(BuildContext context,
      ({String title, String description, IconData icon, int current, int goal}) item) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final unlocked = item.current >= item.goal;
    final mono = context.watch<ThemeProvider>().currentTheme == DayloTheme.monochrome;
    final accent = unlocked || mono ? colors.primary : colors.secondary;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: surface(context, Row(children: [
        Container(
          width: 42, height: 42,
          decoration: BoxDecoration(
            color: accent.withValues(alpha: .12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(item.icon, color: accent),
        ),
        const SizedBox(width: 12),
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(item.title, style: theme.textTheme.titleMedium),
            const SizedBox(height: 3),
            Text(item.description, style: theme.textTheme.bodySmall),
            if (!unlocked) ...[
              const SizedBox(height: 7),
              LinearProgressIndicator(value: (item.current / item.goal).clamp(0.0, 1.0).toDouble(),
                color: accent, backgroundColor: colors.onSurface.withValues(alpha: .16), minHeight: 4),
            ],
          ],
        )),
        const SizedBox(width: 10),
        if (unlocked)
          Icon(Icons.check_circle, color: accent)
        else
          Text('${item.current}/${item.goal}', style: theme.textTheme.labelSmall),
      ]), padding: 12),
    );
  }

  Widget achievements(BuildContext context, GameStats g) {
    final all = achievementItems(g);
    final locked = all.where((a) => a.current < a.goal).toList();
    final unlocked = all.where((a) => a.current >= a.goal).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(child: Text('Achievements', style: Theme.of(context).textTheme.headlineSmall)),
        TextButton(onPressed: () => Navigator.of(context).push(MaterialPageRoute(
          builder: (ctx) => Scaffold(
            appBar: AppBar(title: const Text('Achievements')),
            body: SafeArea(child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text('${unlocked.length}/${all.length} unlocked', style: Theme.of(ctx).textTheme.headlineMedium),
                const SizedBox(height: 18),
                if (locked.isNotEmpty) ...[
                  Text('On going', style: Theme.of(ctx).textTheme.titleMedium),
                  const SizedBox(height: 10),
                  for (final item in locked) achievement(ctx, item),
                  const SizedBox(height: 16),
                ],
                Text('Unlocked', style: Theme.of(ctx).textTheme.titleMedium),
                const SizedBox(height: 10),
                if (unlocked.isEmpty) const Text('Belum ada achievement yang kebuka.'),
                for (final item in unlocked) achievement(ctx, item),
              ],
            )),
          ),
        )), child: const Text('Lihat semua')),
      ]),
      Text('${unlocked.length} of ${all.length} unlocked', style: Theme.of(context).textTheme.bodySmall),
      const SizedBox(height: 10),
      if (locked.isEmpty) surface(context, const Text('Semua achievement udah unlocked!')),
      for (final item in locked.take(3)) achievement(context, item),
    ]);
  }
  Widget quick(
    BuildContext context,
    String title,
    String desc,
    IconData icon,
    VoidCallback action,
  ) => Expanded(
    child: InkWell(
      onTap: action,
      borderRadius: BorderRadius.circular(16),
      child: surface(
        context,
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: Theme.of(context).colorScheme.primary, size: 23),
            const SizedBox(height: 14),
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 6),
            Text(desc, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
        padding: 14,
      ),
    ),
  );
  Widget weeklyCard(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final currentTheme = context.watch<ThemeProvider>().currentTheme;
    final accent = currentTheme == DayloTheme.monochrome ? colors.primary : colors.secondary;
    final count = weeklyCount;
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: currentTheme == DayloTheme.monochrome ? colors.surface : colors.secondaryContainer,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withValues(alpha: .65)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Text('Minggu ini', style: theme.textTheme.titleMedium)),
          TextButton(onPressed: onEditPlan, child: const Text('Atur goal')),
        ]),
        Text(count == null ? '– / ${plan.goal} quests' : '$count / ${plan.goal} quests',
          style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        LinearProgressIndicator(value: count == null ? 0.0 : (count / plan.goal).clamp(0.0, 1.0).toDouble(),
          color: accent, backgroundColor: colors.onSurface.withValues(alpha: .12), minHeight: 6),
        const SizedBox(height: 10),
        Text(count == null ? 'Progress belum tersedia.' : count >= plan.goal
          ? 'Goal achieved! Santai dulu, yuk.'
          : 'Tinggal ${plan.goal - count} quest lagi menuju goal.',
          style: theme.textTheme.bodySmall),
        const SizedBox(height: 6),
        Align(alignment: Alignment.centerLeft, child: TextButton.icon(
          onPressed: () => Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => const DayRecapScreen(weekly: true))),
          icon: const Icon(Icons.calendar_view_week_outlined, size: 17),
          label: const Text('Weekly recap'),
        )),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final typography = Theme.of(context).textTheme;
    final name = (profile['fullName'] ?? profile['username'] ?? 'Main Character').toString().trim();
    final firstName = name.isEmpty ? 'Main Character' : name.split(RegExp(r'\s+')).first;
    final g = stats;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Hey, $firstName!', style: typography.headlineLarge?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 5),
        Text(plan.prompt, style: typography.bodyMedium),
        const SizedBox(height: 18),
        Text('Your era', style: typography.headlineSmall),
        const SizedBox(height: 10),
        if (g == null)
          surface(context, Text(statsError ? 'Progress gagal di-load. Cek koneksi kamu.' : 'Lagi load progress...'))
        else ...[
          eraCard(context, g),
          const SizedBox(height: 10),
          Row(children: [
            stat(context, Icons.auto_awesome, g.points, 'LorePoints'),
            const SizedBox(width: 8),
            stat(context, Icons.local_fire_department_outlined, g.streak, 'Streak'),
            const SizedBox(width: 8),
            stat(context, Icons.emoji_events_outlined, g.count, 'Canon Events'),
          ]),
        ],
        const SizedBox(height: 20),
        Row(children: [
          Expanded(child: Text("Today's plot", style: typography.headlineSmall)),
          Text('DayDrop', style: typography.labelMedium?.copyWith(color: colors.primary)),
        ]),
        const SizedBox(height: 8),
        PlotDayDrop(onOpen: onQuests, completed: dailyCompleted),
        const SizedBox(height: 12),
        Text('Bikin plan', style: typography.headlineSmall),
        const SizedBox(height: 10),
        weeklyCard(context),
        const SizedBox(height: 12),
        IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          quick(context, 'The Outside', 'Cari adventure seru', Icons.explore_outlined, onExplore),
          const SizedBox(width: 10),
          quick(context, 'SharedLore', 'Bikin plan bareng', Icons.people_outline, onFriends),
        ])),
        const SizedBox(height: 20),
        if (g != null) ...[
          const SizedBox(height: 18),
          achievements(context, g),
        ],
        const SizedBox(height: 16),
        const PlotFootprint(),
      ]),
    );
  }
}

