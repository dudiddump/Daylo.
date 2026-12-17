import 'live_places_panel.dart';

import 'package:material_ui/material_ui.dart';

import '../../core/constants/activity_presentation.dart';
import '../../core/constants/quest_guides.dart';
import 'daylo_maps_area.dart';

class QuestGuidePanel extends StatelessWidget {
  final String activityId;
  final String mapsQuery;
  final int? people;
  const QuestGuidePanel({
    super.key,
    required this.activityId,
    this.mapsQuery = '',
    this.people,
  });

  @override
  Widget build(BuildContext context) {
    final guide = questGuides[activityId];
    if (guide == null && mapsQuery.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final places = guide?.places ?? [mapsQuery];
    final minimum = guide?.minimumPeople ?? 1;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          border: Border.all(
            color: theme.colorScheme.primary.withValues(alpha: 0.65),
            width: 1.2,
          ),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${dayloEmoji(activityId)} Your mission',
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(
                minimum > 1
                    ? 'At least $minimum people required.'
                    : 'Solo-friendly. Bring company if suitable.',
              ),
              if (people != null && people! < minimum)
                const Text('Invite another person before starting this quest.'),
              if (guide != null)
                for (var i = 0; i < guide.steps.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text('${i + 1}. ${guide.steps[i]}'),
                  ),
              const SizedBox(height: 18),
              Text('Where to go?', style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              const DayloMapsAreaPicker(),
              // DAYLO_GEOAPIFY_GUIDE
              const SizedBox(height: 8),
              LivePlacesPanel(activityId: activityId, mapsQuery: mapsQuery),

              const SizedBox(height: 8),
              for (final place in places)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.place_outlined),
                  title: Text(place),
                  trailing: const Icon(Icons.open_in_new, size: 16),
                  onTap: () => dayloOpenMaps(context, place),
                ),
              Text(
                'Search suggestions, not verified venues. Check actual prices, hours and eligibility on Maps or with the venue. Estimates exclude transport and parking.',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
