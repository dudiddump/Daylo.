import '../shared/daylo_maps_area.dart';
import '../friends/group_lore_screen.dart';
import '../friends/cast_screen.dart';
import '../friends/explore_friend_picker.dart';
import '../shared/quest_guide_panel.dart';
import '../../core/theme/cherry_outline.dart';

import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/activity.dart';
import '../../services/quest_service.dart';
import '../../services/gamification_service.dart';
import '../shared/quest_reward_label.dart';
import '../quests/quest_detail_screen.dart';

class ActivityDetailScreen extends StatefulWidget {
  final Activity activity;
  final int people;
  final String? plannedLocation;
  final String? plannedPlaceId;

  const ActivityDetailScreen({
    super.key,
    required this.activity,
    required this.people,
    this.plannedLocation,
    this.plannedPlaceId,
  });

  @override
  State<ActivityDetailScreen> createState() => _ActivityDetailScreenState();
}

class _ActivityDetailScreenState extends State<ActivityDetailScreen> {
  // DAYLO_FRIEND_PICKER
  Map<String, String> _dayloSelectedFriends = {};
  bool _isSaving = false;
  bool _isSaved = false;
  String? _savedQuestId;

  Activity get activity => widget.activity;

  int get people => widget.people;

  // GOOGLE MAPS

  Future<void> openMaps() async {
    final uri = Uri.https('www.google.com', '/maps/search/', {
      'api': '1',
      'query': dayloMapsQuery(activity.mapsQuery) /* DAYLO_DETAIL_MAPS */,
    });

    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);

      if (!opened) {
        throw Exception('Unable to open maps');
      }
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal membuka Google Maps.')),
      );
    }
  }

  // ADD TO MY QUEST GUEH

  Future<void> addToQuest() async {
    if (_isSaving || _isSaved) return;

    setState(() {
      _isSaving = true;
    });

    try {
      final id = await QuestService().addActivityQuest(
        activity,
        people: people,
        selectedFriends: _dayloSelectedFriends,
        plannedLocation: widget.plannedLocation,
        plannedPlaceId: widget.plannedPlaceId,
      );

      if (!mounted) return;

      setState(() {
        _isSaved = true;
        _savedQuestId = id;
      });

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Masuk My Quest Gueh! +${GameStats.pointsForSource('outside')} LP setelah selesai.'),
        action: SnackBarAction(label: 'See quest', onPressed: () { if (context.mounted) openQuestDetails(context, id); })));
    } catch (e) {
      debugPrint('Save quest error: $e');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal menyimpan quest. Coba lagi.')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final typography = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('The Outside')),

      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),

            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),

              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,

                children: [
                  Container(
                    height: 104,

                    decoration: BoxDecoration(
                      color: colors.primary.withValues(alpha: 0.10),

                      borderRadius: BorderRadius.circular(16),
                    ),

                    child: Center(
                      child: Text(activity.emoji, style: const TextStyle(fontSize: 48)),
                    ),
                  ),

                  const SizedBox(height: 24),

                  Text(
                    activity.category.toUpperCase(),

                    style: GoogleFonts.spaceMono(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: colors.primary,
                    ),
                  ),

                  const SizedBox(height: 10),

                  Text(activity.title, style: typography.headlineLarge),

                  const SizedBox(height: 16),

                  Text(
                    activity.description,

                    style: typography.bodyLarge?.copyWith(height: 1.7),
                  ),

                  const SizedBox(height: 24),

                  Card(
                    elevation: 0,
                    color: colors.surface,
                    shape: dayloCherryCardShape(context),

                    child: Padding(
                      padding: const EdgeInsets.all(16),

                      child: Column(
                        children: [
                          ListTile(
                            leading: const Icon(Icons.schedule),

                            title: const Text('Durasi'),

                            subtitle: Text(activity.duration),
                          ),

                          ListTile(
                            leading: const Icon(Icons.payments_outlined),

                            title: const Text('Estimasi per orang'),

                            subtitle: Text(activity.priceLabel),
                          ),

                          ListTile(
                            leading: const Icon(Icons.people_outline),

                            title: Text(
                              'Estimated total '
                              '($people ${people == 1 ? "person" : "people"})',
                            ),

                            subtitle: Text(activity.totalPriceLabel(people)),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  Text(
                    'Prices are estimates. Actual costs '
                    'may vary by venue and activity.',

                    style: typography.bodySmall,
                  ),

                  const SizedBox(height: 24),

                  // SAVE QUEST
                  if (people > 1) ...[
                    ExploreFriendPicker(
                      capacity: people - 1,
                      selected: _dayloSelectedFriends,
                      onChanged: (value) =>
                          setState(() => _dayloSelectedFriends = value),
                    ),
                    if (people == 2 && _dayloSelectedFriends.length == 1)
                      OutlinedButton.icon(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => CastScreen(
                              showPlans: true,
                              initialFriend: _dayloSelectedFriends.keys.first,
                              initialTitle: activity.title,
                            ),
                          ),
                        ),
                        icon: const Icon(Icons.event_outlined),
                        label: const Text('Ajak ke SharedLore'),
                      ),
                    const SizedBox(height: 12),
                  ],
                  // DAYLO_GROUP_INVITE
                  if (people >= 3 &&
                      people <= 4 &&
                      _dayloSelectedFriends.length == people - 1)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: OutlinedButton.icon(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => GroupLoreScreen(
                              initialFriends: _dayloSelectedFriends.keys
                                  .toList(),
                              initialTitle: activity.title,
                            ),
                          ),
                        ),
                        icon: const Icon(Icons.group_outlined),
                        label: const Text('Bikin Group SharedLore'),
                      ),
                    ),
                  QuestGuidePanel(
                    activityId: activity.id,
                    mapsQuery: activity.mapsQuery,
                    people: people,
                  ),
                  if (!_isSaved) ...[
                    const QuestRewardLabel(quest: {'source': 'outside', 'status': 'active'}),
                    const SizedBox(height: 8),
                  ],
                  ElevatedButton.icon(
                    onPressed: _isSaving ? null : _isSaved && _savedQuestId != null
                        ? () => openQuestDetails(context, _savedQuestId!) : addToQuest,

                    icon: Icon(
                      _isSaved ? Icons.check_circle_outline : Icons.add_task,
                    ),

                    label: Text(
                      _isSaving
                          ? 'Saving...'
                          : _isSaved
                          ? 'See quest'
                          : 'Add to My Quest Gueh',
                    ),
                  ),

                  const SizedBox(height: 12),

                  // GOOGLE MAPS
                  OutlinedButton.icon(
                    onPressed: openMaps,

                    icon: const Icon(Icons.location_on_outlined),

                    label: const Text('Cari tempat di Maps'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

