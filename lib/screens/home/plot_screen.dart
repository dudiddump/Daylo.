import '../footprint/footprint_screen.dart';

import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../providers/theme_provider.dart';
import '../../services/gamification_service.dart';

class PlotScreen extends StatelessWidget {
  final Map<String, dynamic> profile;
  final VoidCallback onExplore, onQuests, onFriends;
  final GameStats? stats;
  final bool statsError;
  const PlotScreen({
    super.key,
    required this.profile,
    required this.onExplore,
    required this.onQuests,
    required this.onFriends,
    this.stats,
    this.statsError = false,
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
            Icon(icon, color: colors.primary, size: 24),
            const SizedBox(height: 10),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '$number',
                style: GoogleFonts.spaceMono(
                  fontSize: 23,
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
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: colors.primary,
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
                  color: colors.onPrimary,
                ),
              ),
              const Spacer(),
              Icon(Icons.auto_awesome, color: colors.onPrimary),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            g.era,
            style: GoogleFonts.sora(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: colors.onPrimary,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Text(
                'LEVEL ${g.level.toString().padLeft(2, '0')}',
                style: GoogleFonts.spaceMono(
                  fontSize: 11,
                  color: colors.onPrimary,
                ),
              ),
              const Spacer(),
              Text(
                '${g.progress} / 100 LP',
                style: GoogleFonts.spaceMono(
                  fontSize: 11,
                  color: colors.onPrimary,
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
              color: colors.onPrimary,
              backgroundColor: colors.onPrimary.withValues(alpha: 0.2),
            ),
          ),
        ],
      ),
    );
  }

  Widget achievement(
    BuildContext context,
    String title,
    String description,
    IconData icon,
    bool unlocked,
  ) {
    final colors = Theme.of(context).colorScheme;
    final typography = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: surface(
        context,
        Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: colors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                unlocked ? icon : Icons.lock_outline,
                color: unlocked
                    ? colors.primary
                    : colors.onSurface.withValues(alpha: 0.55),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: typography.titleMedium),
                  const SizedBox(height: 4),
                  Text(description, style: typography.bodySmall),
                ],
              ),
            ),
            if (unlocked)
              Icon(Icons.check_circle_outline, color: colors.primary),
          ],
        ),
        padding: 13,
      ),
    );
  }

  Widget achievements(BuildContext context, GameStats g) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      achievement(
        context,
        'First Plot',
        'Complete your first quest.',
        Icons.flag_outlined,
        g.count >= 1,
      ),
      achievement(
        context,
        'Explorer',
        'Complete 5 quests from The Outside.',
        Icons.explore_outlined,
        g.outsideCount >= 5,
      ),
      achievement(
        context,
        'On Fire',
        'Reach a 3-day streak.',
        Icons.local_fire_department_outlined,
        g.longestStreak >= 3,
      ),
      achievement(
        context,
        'Memory Maker',
        'Complete 10 Canon Events.',
        Icons.camera_alt_outlined,
        g.count >= 10,
      ),
      achievement(
        context,
        'Daily Devotee',
        'Complete 5 DayDrops.',
        Icons.auto_awesome,
        g.dailyCount >= 5,
      ),
      achievement(
        context,
        'Main Character',
        'Earn 500 LorePoints.',
        Icons.emoji_events_outlined,
        g.points >= 500,
      ),
    ],
  );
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
            Icon(icon, color: Theme.of(context).colorScheme.primary, size: 28),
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
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final typography = Theme.of(context).textTheme;
    final name =
        (profile['fullName'] ?? profile['username'] ?? 'Main Character')
            .toString()
            .trim();
    final firstName = name.isEmpty
        ? 'Main Character'
        : name.split(RegExp(r'\s+')).first;
    final g = stats;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'YOUR OFFLINE ERA',
            style: GoogleFonts.spaceMono(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
              color: colors.primary,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Hey, $firstName!',
            style: typography.headlineLarge?.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: -1,
            ),
          ),
          const SizedBox(height: 10),
          Text('Ready to make today canon?', style: typography.bodyMedium),
          const SizedBox(height: 24),
          if (g == null)
            surface(
              context,
              Text(
                statsError
                    ? 'Could not load your progress. Check your connection.'
                    : 'Loading your progress...',
              ),
            )
          else ...[
            eraCard(context, g),
            const SizedBox(height: 14),
            Row(
              children: [
                stat(context, Icons.auto_awesome, g.points, 'LorePoints'),
                const SizedBox(width: 9),
                stat(
                  context,
                  Icons.local_fire_department_outlined,
                  g.streak,
                  'On Fire',
                ),
                const SizedBox(width: 9),
                stat(
                  context,
                  Icons.emoji_events_outlined,
                  g.count,
                  'Canon Events',
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'Best streak: ${g.longestStreak} ${g.longestStreak == 1 ? "day" : "days"}',
              style: typography.bodySmall,
            ),
          ],
          const SizedBox(height: 28),
          Row(
            children: [
              Expanded(child: Text('DayDrop', style: typography.headlineSmall)),
              Text(
                'YOUR DAILY PLOT',
                style: GoogleFonts.spaceMono(
                  fontSize: 10,
                  color: colors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          surface(
            context,
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: Icon(
                    Icons.explore_outlined,
                    size: 32,
                    color: colors.primary,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'A little adventure awaits.',
                  style: typography.headlineSmall,
                ),
                const SizedBox(height: 10),
                Text(
                  'Discover something new outside your usual routine.',
                  style: typography.bodyMedium,
                ),
                const SizedBox(height: 18),
                ElevatedButton(
                  onPressed: onQuests,
                  child: const Text('Explore my quests'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          Text("What's the plan?", style: typography.headlineSmall),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              quick(
                context,
                'The Outside',
                'Find an adventure',
                Icons.explore_outlined,
                onExplore,
              ),
              const SizedBox(width: 12),
              quick(
                context,
                'SharedLore',
                'Make plans together',
                Icons.people_outline,
                onFriends,
              ),
            ],
          ),
          if (g != null) ...[
            const SizedBox(height: 28),
            Text('Achievements', style: typography.headlineSmall),
            const SizedBox(height: 8),
            Text(
              'Little wins from your offline era.',
              style: typography.bodySmall,
            ),
            const SizedBox(height: 14),
            achievements(context, g),
          ],
          const SizedBox(height: 20),
          // DAYLO_FOOTPRINT
          const SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const FootprintScreen())),
            icon: const Icon(Icons.map_outlined),
            label: const Text('The Footprint'),
          ),
          Text(
            'Less scrolling. More living.',
            textAlign: TextAlign.center,
            style: typography.bodySmall?.copyWith(
              color: colors.onSurface.withValues(alpha: 0.6),
            ),
          ),
        ],
      ),
    );
  }
}
