import '../../services/canon_service.dart';
import '../vault/lore_vault_screen.dart';
import '../../core/constants/activity_presentation.dart';
import '../shared/quest_guide_panel.dart';

import 'dart:async';

import '../../core/theme/cherry_outline.dart';

import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../services/quest_service.dart';
import '../../services/offline_plan.dart';
import 'complete_quest_screen.dart';
import 'quest_detail_screen.dart';
import 'mini_drop_card.dart';
import 'upcoming_shared_lore.dart';
import '../friends/cast_screen.dart';
import '../friends/group_lore_screen.dart';

class QuestsScreen extends StatefulWidget {
  final Map<String, dynamic> profile;

  final OfflinePlan plan;
  final int sectionRequest;
  final bool openShared;
  const QuestsScreen({super.key, required this.profile, this.plan = const OfflinePlan(), this.sectionRequest = 0, this.openShared = false});

  @override
  State<QuestsScreen> createState() => _QuestsScreenState();
}

class _QuestsScreenState extends State<QuestsScreen> {
  final QuestService _service = QuestService();

  bool _isLoading = false;
  final _dayDropAnchor = GlobalKey();
  final _sharedAnchor = GlobalKey();
  int _handledRequest = 0;
  // DAYLO_FINAL_DAILY
  String _dayKey = '';
  late String _dailyBudget = widget.plan.initialBudget;
  final _budgetLow = TextEditingController(text: '1');
  final _budgetHigh = TextEditingController(text: '100000');
  Timer? _dayTimer;

  String _questFilter = 'all';
  final _questScroll = ScrollController();

  late Stream<DocumentSnapshot<Map<String, dynamic>>> _dailyStream;

  late final Stream<QuerySnapshot<Map<String, dynamic>>> _questsStream;

  @override
  void initState() {
    super.initState();

    _dayKey = _service.todayKey;
    _dailyStream = _service.watchDailyQuest(dateKey: _dayKey);
    _questsStream = _service.watchQuests();
    _dayTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (!mounted || _isLoading || _dayKey == _service.todayKey) return;
      setState(() {
        _dayKey = _service.todayKey;
        _dailyBudget = widget.plan.initialBudget;
        _dailyStream = _service.watchDailyQuest(dateKey: _dayKey);
      });
    });
  }

  void _scrollToRequestedSection() {
    final request = widget.sectionRequest;
    if (request == 0 || request == _handledRequest) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || request != widget.sectionRequest || request == _handledRequest) return;
      final target = (widget.openShared ? _sharedAnchor : _dayDropAnchor).currentContext;
      if (target == null) return;
      _handledRequest = request;
      Scrollable.ensureVisible(target, duration: const Duration(milliseconds: 280), alignment: .04);
    });
  }

  @override
  void didUpdateWidget(covariant QuestsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.plan.barrier != widget.plan.barrier && !_isLoading) {
      _dailyBudget = widget.plan.initialBudget;
    }
  }

  @override
  void dispose() {
    _dayTimer?.cancel();
    _questScroll.dispose();
    _budgetLow.dispose();
    _budgetHigh.dispose();
    super.dispose();
  }

  List<String> get vibes {
    final raw = widget.profile['vibePreferences'];
    return {...(raw is List ? raw.whereType<String>() : <String>[]), ...widget.plan.preferredCategories}.toList();
  }

  // SHOW MESSAGE

  void showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  // ASYNC ACTION

  Future<void> runAction(Future<void> Function() action) async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
    });

    try {
      await action().timeout(
        const Duration(seconds: 25),
      ); // DAYLO_ACTION_TIMEOUT
    } catch (e) {
      debugPrint('Quest error: $e');
      if (!mounted) return;
      if (e is StateError) {
        showMessage(e.message.toString());
        return;
      }
      if (!mounted) return;
      if (e is TimeoutException) {
        showMessage(
          'Server response is delayed. Check quest status before retrying.',
        );
        return;
      }
      if (e is FirebaseException) {
        showMessage('Firestore: ${e.code}. Check connection and Rules.');
        return;
      }

      if (!mounted) return;

      showMessage('Something went wrong. Coba lagi ya.');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // FORMAT PRICE

  String formatPrice(int value) {
    if (value == 0) return 'Rp0';

    if (value % 1000 == 0) {
      return 'Rp${value ~/ 1000}K';
    }

    return 'Rp$value';
  }

  // CREATE PERSONAL QUEST

  Future<void> createQuest() async {
    final result = await showDialog<Map<String, String>>(
      context: context,

      builder: (_) => const CreateQuestDialog(),
    );

    if (result == null || !mounted) return;

    await runAction(() async {
      final id = await _service.addPersonalQuest(
        title: result['title']!,
        description: result['description']!,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: const Text('New quest unlocked!'),
        action: SnackBarAction(label: 'See quest', onPressed: () { if (context.mounted) openQuestDetails(context, id); }),
      ));
    });
  }

  // DELETE QUEST

  Future<void> confirmDelete(String id, String title) async {
    final confirmed = await showDialog<bool>(
      context: context,

      builder: (dialogContext) => AlertDialog(
        title: const Text('Drop this quest?'),

        content: Text('Remove "$title" from My Quest Gueh?'),

        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, false);
            },

            child: const Text('Keep it'),
          ),

          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, true);
            },

            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    await runAction(() => _service.deleteQuest(id));
  }

  // OPEN MAKE IT CANON

  Future<void> openCompleteQuest(
    String questId,
    Map<String, dynamic> quest,
  ) async {
    if (quest['status'] != 'active') return;
    final date = quest['endsAt'] ?? quest['scheduledAt'];
    if (date is Timestamp && DateTime.now().isBefore(date.toDate())) {
      showMessage('Make it Canon after the scheduled time.');
      return;
    }

    final completed = await Navigator.push<bool>(
      context,

      MaterialPageRoute(
        builder: (_) => CompleteQuestScreen(questId: questId, quest: quest),
      ),
    );

    if (completed != true || !mounted) return;

    showMessage(
      'Canon Event unlocked! '
      'You made it happen!',
    );
  }

  // DAILY QUEST CARD

  Widget buildDailyCard(Map<String, dynamic>? data, {required bool completed}) {
    final colors = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final ink = dark ? colors.onSurface : colors.onPrimary;
    final hero = dark ? colors.surface : colors.primary;

    final accepted = data?['accepted'] == true;

    final rerolls = (data?['rerolls'] as num?)?.toInt() ?? 0;

    final remaining = (3 - rerolls).clamp(0, 3).toInt();

    final price = dayloDataPrice(data); // DAYLO_QUEST_PRESENTATION

    return Container(
      padding: const EdgeInsets.all(22),

      decoration: BoxDecoration(
        color: hero,
        border: dark ? Border.all(color: colors.secondary.withValues(alpha: .65)) : null,
        borderRadius: BorderRadius.circular(16),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,

        children: [
          Row(
            children: [
              Icon(
                completed ? Icons.emoji_events_outlined : Icons.auto_awesome,

                color: dark ? colors.secondary : ink,
                size: 30,
              ),

              const Spacer(),

              Text(
                completed ? 'CANON EVENT' : "TODAY'S PLOT",

                style: GoogleFonts.spaceMono(
                  fontSize: 11,
                  color: ink,
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          Text(
            data?['title']?.toString() ?? 'A little adventure awaits.',

            style: GoogleFonts.sora(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: ink,
              height: 1.25,
            ),
          ),

          const SizedBox(height: 12),

          Text(
            data?['description']?.toString() ??
                'Ready to discover your daily quest?',

            style: GoogleFonts.plusJakartaSans(
              fontSize: 14,
              height: 1.6,
              color: ink,
            ),
          ),

          if (data != null) ...[
            const SizedBox(height: 20),

            Wrap(
              spacing: 18,
              runSpacing: 10,

              children: [
                Text(
                  price,

                  style: GoogleFonts.spaceMono(
                    fontSize: 12,
                    color: ink,
                  ),
                ),

                Text(
                  data['duration']?.toString() ?? '',

                  style: GoogleFonts.spaceMono(
                    fontSize: 12,
                    color: ink,
                  ),
                ),
              ],
            ),
          ],

          const SizedBox(height: 24),

          if (data == null) ...[
            Text(
              'Wallet Check',
              style: TextStyle(
                color: ink,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(12),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  isExpanded: true,
                  value: _dailyBudget,
                  itemHeight: null,
                  items: QuestService.budgetLabels.entries
                      .map(
                        (e) => DropdownMenuItem<String>(
                          value: e.key,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Text(e.value, softWrap: true),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: _isLoading
                      ? null
                      : (value) {
                          if (value != null) {
                            setState(() => _dailyBudget = value);
                          }
                        },
                ),
              ),
            ),
            const SizedBox(height: 8),
            if (_dailyBudget == 'custom') ...[
              TextField(controller: _budgetLow, enabled: !_isLoading,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Minimum (Rp)')),
              const SizedBox(height: 8),
              TextField(controller: _budgetHigh, enabled: !_isLoading,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Maximum (Rp)')),
              const SizedBox(height: 8),
            ],
            Text(
              'Solo-friendly quests. Budget is fixed after reveal.',
              style: TextStyle(color: ink, fontSize: 12),
            ),
            const SizedBox(height: 12),
          ] else if (data['budgetChoice'] != null) ...[
            Text(
              data['budgetChoice'] == 'custom'
                  ? '${dayloMoney(data['budgetLow'] as num? ?? 0)}–${dayloMoney(data['budgetHigh'] as num? ?? 0)}'
                  : QuestService.budgetLabels[data['budgetChoice']] ?? 'Any Budget',
              style: TextStyle(color: ink, fontSize: 12),
            ),
            const SizedBox(height: 12),
          ],
          // REVEAL / ACCEPT
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: dark ? colors.primary : ink,
              foregroundColor: dark ? colors.onPrimary : colors.primary,
            ),

            onPressed: _isLoading || accepted || completed
                ? null
                : () {
                    if (data == null) {
                      final low = int.tryParse(_budgetLow.text.trim());
                      final high = int.tryParse(_budgetHigh.text.trim());
                      if (_dailyBudget == 'custom' &&
                          (low == null || high == null || low < 0 || high < low)) {
                        showMessage('Enter a valid minimum and maximum budget.');
                        return;
                      }
                      runAction(
                        () => _service.revealDailyQuest(
                          vibes,
                          budget: _dailyBudget,
                          low: low,
                          high: high,
                        ),
                      );
                    } else {
                      runAction(_service.acceptDailyQuest);
                    }
                  },

            child: Text(
              completed
                  ? 'Daily Quest Completed!'
                  : accepted
                  ? 'Quest Accepted!'
                  : data == null
                  ? 'Reveal my quest'
                  : 'Accept Quest',
            ),
          ),

          // PLOT TWIST
          if (data != null && !accepted && !completed) ...[
            const SizedBox(height: 10),

            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: ink),

              onPressed: _isLoading || remaining == 0
                  ? null
                  : () {
                      runAction(() => _service.rerollDailyQuest(vibes));
                    },

              icon: const Icon(Icons.shuffle, size: 20),

              label: Text('Plot Twist ($remaining left)'),
            ),
          ],

          // ACCEPTED INFORMATION
          if (accepted && !completed) ...[
            const SizedBox(height: 8),
            OutlinedButton(
              style: OutlinedButton.styleFrom(foregroundColor: ink),
              onPressed: () => openQuestDetails(context, 'daily_$_dayKey'),
              child: const Text('See quest'),
            ),
            const SizedBox(height: 12),

            Text(
              'Find your accepted quest below '
              'and make it canon!',

              textAlign: TextAlign.center,

              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                height: 1.5,
                color: ink,
              ),
            ),
          ],

          // COMPLETED INFORMATION
          if (completed) ...[
            const SizedBox(height: 12),

            Text(
              'You made today canon. '
              'Come back tomorrow for a new quest!',

              textAlign: TextAlign.center,

              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                height: 1.5,
                color: ink,
              ),
            ),
          ],

          if (_isLoading)
            Padding(
              padding: const EdgeInsets.only(top: 12),

              child: LinearProgressIndicator(color: ink),
            ),
        ],
      ),
    );
  }

  // QUEST SOURCE LABEL

  String sourceLabel(String? source) {
    switch (source) {
      case 'miniDrop':
        return 'MiniDrop';
      case 'dayDrop':
        return 'DayDrop';

      case 'outside':
        return 'From The Outside';

      case 'sharedLore':
        return 'SharedLore';

      default:
        return 'Personal Quest';
    }
  }

  // QUEST STATUS FILTER

  Widget buildQuestFilters() {
    final colors = Theme.of(context).colorScheme;

    const filters = {
      'all': 'All',
      'active': 'In Progress',
      'completed': 'Completed',
    };

    return Wrap(
      spacing: 8,
      runSpacing: 8,

      children: filters.entries.map((entry) {
        final selected = _questFilter == entry.key;

        return ChoiceChip(
          label: Text(entry.value),

          selected: selected,

          showCheckmark: false,

          selectedColor: colors.primary,

          backgroundColor: colors.surface,

          labelStyle: TextStyle(
            fontSize: 12,

            color: selected ? colors.onPrimary : colors.onSurface,
          ),

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(30),
          ),

          onSelected: (_) {
            setState(() {
              _questFilter = entry.key;
            });
          },
        );
      }).toList(),
    );
  }

  // QUEST CARD

  Widget buildQuestCard(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final colors = Theme.of(context).colorScheme;
    final typography = Theme.of(context).textTheme;

    final data = doc.data();

    final title = data['title']?.toString() ?? 'Untitled Quest';

    final description = data['description']?.toString() ?? '';

    final source = data['source']?.toString();

    final completed = data['status'] == 'completed';

    final active = data['status'] == 'active';
    final scheduled = data['endsAt'] ?? data['scheduledAt'];
    final upcoming = active && scheduled is Timestamp && DateTime.now().isBefore(scheduled.toDate());

    final people = (data['people'] as num?)?.toInt() ?? 1;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),

      child: Container(
        padding: const EdgeInsets.all(16),

        decoration: BoxDecoration(
          color: colors.surface,

          borderRadius: BorderRadius.circular(16),

          border: dayloOutlinedCard(
            context,
            color: colors.onSurface.withValues(alpha: 0.08),
          ),
        ),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,

          children: [
            // QUEST HEADER

            Row(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                Container(
                  width: 46,
                  height: 46,

                  decoration: BoxDecoration(
                    color: colors.primary.withValues(alpha: 0.1),

                    borderRadius: BorderRadius.circular(14),
                  ),

                  child: Icon(
                    completed
                        ? Icons.check_circle_outline
                        : source == 'dayDrop'
                        ? Icons.auto_awesome
                        : Icons.flag_outlined,

                    color: colors.primary,
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,

                    children: [
                      Text(
                        sourceLabel(source),

                        style: GoogleFonts.spaceMono(
                          fontSize: 10,
                          color: colors.primary,
                        ),
                      ),

                      const SizedBox(height: 6),

                      Text(dayloDataTitle(data), style: typography.titleMedium),
                    ],
                  ),
                ),

                if (source != 'dayDrop' && source != 'miniDrop' && active)
                  IconButton(
                    tooltip: 'Delete quest',

                    onPressed: _isLoading
                        ? null
                        : () => confirmDelete(doc.id, title),

                    icon: const Icon(Icons.delete_outline, size: 20),
                  ),
              ],
            ),

            // DESCRIPTION
            if (description.isNotEmpty) ...[
              const SizedBox(height: 14),

              Text(
                description,

                style: typography.bodySmall?.copyWith(height: 1.6),
              ),
            ],

            const SizedBox(height: 16),

            // QUEST DETAILS
            Wrap(
              spacing: 14,
              runSpacing: 8,

              children: [
                if (data['duration'] != null)
                  Row(
                    mainAxisSize: MainAxisSize.min,

                    children: [
                      Icon(Icons.schedule, size: 16, color: colors.primary),

                      const SizedBox(width: 6),

                      Text(
                        data['duration'].toString(),

                        style: typography.bodySmall,
                      ),
                    ],
                  ),

                Row(
                  mainAxisSize: MainAxisSize.min,

                  children: [
                    Icon(Icons.people_outline, size: 16, color: colors.primary),

                    const SizedBox(width: 6),

                    Text(
                      '$people '
                      '${people == 1 ? "person" : "people"}',

                      style: typography.bodySmall,
                    ),
                  ],
                ),
              ],
            ),

            const SizedBox(height: 16),

            // STATUS
            Align(
              alignment: Alignment.centerLeft,

              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),

                decoration: BoxDecoration(
                  color: completed
                      ? Colors.green.withValues(alpha: 0.15)
                      : colors.primary.withValues(alpha: 0.08),

                  borderRadius: BorderRadius.circular(30),
                ),

                child: Row(
                  mainAxisSize: MainAxisSize.min,

                  children: [
                    Icon(
                      completed ? Icons.check_circle : Icons.pending_outlined,

                      size: 16,

                      color: completed ? Colors.green : colors.primary,
                    ),

                    const SizedBox(width: 6),

                    Text(
                      completed
                          ? 'Completed'
                          : upcoming
                          ? 'Upcoming'
                          : active
                          ? 'In Progress'
                          : 'Unavailable',

                      style: typography.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 18),

            if (active && data['activityId'] != null)
              QuestGuidePanel(
                key: ValueKey(doc.id),
                activityId: data['activityId'].toString(),
                mapsQuery: data['mapsQuery']?.toString() ?? '',
                people: people,
              ),
            if (data['plannedFriends'] is Map &&
                (data['plannedFriends'] as Map).isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'Going with: ${(data['plannedFriends'] as Map).values.map((v) => '@$v').join(', ')}',
                ),
              ),
            if (scheduled is Timestamp)
              Padding(padding: const EdgeInsets.only(bottom: 8),
                child: Text('Scheduled: ${MaterialLocalizations.of(context).formatFullDate(scheduled.toDate().toLocal())} · ${TimeOfDay.fromDateTime(scheduled.toDate().toLocal()).format(context)}')),
            // COMPLETE QUEST BUTTON
            if (active)
              ElevatedButton.icon(
                onPressed: _isLoading || upcoming
                    ? null
                    : () => openCompleteQuest(doc.id, data),

                icon: const Icon(Icons.add_a_photo_outlined, size: 20),

                label: Text(upcoming ? 'Available after scheduled time' : 'Make it Canon'),
              )
            else if (completed)
              Container(
                padding: const EdgeInsets.all(14),

                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.06),

                  borderRadius: BorderRadius.circular(14),
                ),

                child: Row(
                  children: [
                    Icon(Icons.auto_awesome, color: colors.primary, size: 18),

                    const SizedBox(width: 8),

                    Expanded(
                      child: Text(
                        'Canon Event unlocked!',

                        style: typography.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  // EMPTY STATE

  Widget buildEmptyState() {
    final colors = Theme.of(context).colorScheme;
    final typography = Theme.of(context).textTheme;

    String title;
    String description;

    switch (_questFilter) {
      case 'active':
        title = 'No active quests.';

        description = 'Time to start a new adventure!';

        break;

      case 'completed':
        title = 'No completed quests yet.';

        description = 'Make your first Canon Event.';

        break;

      default:
        title = 'Your story starts here.';

        description =
            'Create a quest or find '
            'one in The Outside.';
    }

    return Container(
      padding: const EdgeInsets.all(24),

      decoration: BoxDecoration(
        color: colors.surface,

        borderRadius: BorderRadius.circular(16),
        border: dayloCherryBorder(context),
      ),

      child: Column(
        children: [
          Icon(Icons.flag_outlined, size: 42, color: colors.primary),

          const SizedBox(height: 12),

          Text(
            title,

            textAlign: TextAlign.center,

            style: typography.titleMedium,
          ),

          const SizedBox(height: 8),

          Text(
            description,

            textAlign: TextAlign.center,

            style: typography.bodySmall,
          ),
        ],
      ),
    );
  }

  // QUEST LIST

  Widget buildQuestList(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> quests,
  ) {
    final filtered = quests.where((doc) {
      if (_questFilter == 'all') return true;

      return doc.data()['status'] == _questFilter;
    }).toList();

    if (filtered.isEmpty) {
      return buildEmptyState();
    }

    return LayoutBuilder(builder: (context, constraints) {
      final width = (constraints.maxWidth - 10) / 2;
      final theme = Theme.of(context);
      final dark = theme.brightness == Brightness.dark;
      final completedAccent = dark ? const Color(0xFF8ED9AB) : const Color(0xFF286B44);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (filtered.length > 2)
            Row(mainAxisAlignment: MainAxisAlignment.end, children: [
              Text('Swipe for more', style: theme.textTheme.labelSmall),
              IconButton(
                tooltip: 'Next quests',
                onPressed: () {
                  if (!_questScroll.hasClients) return;
                  final position = _questScroll.position;
                  final target = position.pixels >= position.maxScrollExtent - 2
                    ? 0.0 : (position.pixels + width + 10).clamp(0.0, position.maxScrollExtent).toDouble();
                  _questScroll.animateTo(target, duration: const Duration(milliseconds: 260), curve: Curves.easeOut);
                },
                icon: const Icon(Icons.chevron_right, size: 20),
              ),
            ]),
          SizedBox(
            height: 216,
            child: ListView.separated(
              controller: _questScroll,
              scrollDirection: Axis.horizontal,
              itemCount: filtered.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final doc = filtered[index];
                final data = doc.data();
                final completed = data['status'] == 'completed';
                return SizedBox(
                  width: width,
                  child: Card(
                    margin: EdgeInsets.zero,
                    clipBehavior: Clip.antiAlias,
                    color: completed ? Color.alphaBlend(
                      completedAccent.withValues(alpha: .10), theme.colorScheme.surface)
                      : theme.colorScheme.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(color: completed ? completedAccent.withValues(alpha: .65)
                        : theme.colorScheme.primary.withValues(alpha: .45)),
                    ),
                    child: InkWell(
                      onTap: () => showQuestDetails(doc),
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: SizedBox(
                              width: double.infinity, height: 80,
                              child: completed
                                ? _QuestPhotoPreview(key: ValueKey(doc.id), canonId: (data['canonId'] ?? doc.id).toString())
                                : ColoredBox(
                                    color: theme.colorScheme.primary.withValues(alpha: .09),
                                    child: Icon(Icons.flag_outlined, color: theme.colorScheme.primary),
                                  ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(sourceLabel(data['source']?.toString()),
                            style: theme.textTheme.labelSmall,
                            maxLines: 1, overflow: TextOverflow.ellipsis),
                          const SizedBox(height: 4),
                          Text(dayloDataTitle(data), style: theme.textTheme.titleSmall,
                            maxLines: 2, overflow: TextOverflow.ellipsis),
                          const Spacer(),
                          Text(completed ? '✓ Completed' : 'In progress',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: completed ? completedAccent : theme.colorScheme.primary)),
                          Row(children: [
                            Expanded(child: Text('See details', style: theme.textTheme.labelSmall)),
                            const Icon(Icons.chevron_right, size: 16),
                          ]),
                        ]),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      );
    });
  }

  void showQuestDetails(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    openQuestDetails(context, doc.id);
  }

  // MAIN SCREEN

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final typography = Theme.of(context).textTheme;

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _questsStream,

      builder: (context, questSnapshot) {
        final quests =
            questSnapshot.data?.docs ??
            <QueryDocumentSnapshot<Map<String, dynamic>>>[];

        final activeCount = quests.where((doc) {
          return doc.data()['status'] == 'active';
        }).length;

        final completedCount = quests.where((doc) {
          return doc.data()['status'] == 'completed';
        }).length;

        _scrollToRequestedSection();
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,

            children: [
              // PAGE HEADER

              Text(
                'MAKE TODAY CANON',

                style: GoogleFonts.spaceMono(
                  fontSize: 11,
                  letterSpacing: 1.2,
                  color: colors.primary,
                ),
              ),

              const SizedBox(height: 10),

              Text('Quests.', style: typography.headlineLarge),

              const SizedBox(height: 10),

              Text(
                'Small missions. Big memories.',

                style: typography.bodyMedium,
              ),

              const SizedBox(height: 24),

              // QUEST STATISTICS
              if (questSnapshot.hasData && !questSnapshot.hasError)
                Row(
                  children: [
                    Expanded(
                      child: buildStat(
                        'In Progress',
                        activeCount,
                        Icons.pending_outlined,
                      ),
                    ),

                    const SizedBox(width: 12),

                    Expanded(
                      child: buildStat(
                        'Completed',
                        completedCount,
                        Icons.check_circle_outline,
                      ),
                    ),
                  ],
                ),

              const SizedBox(height: 30),

              // DAYDROP HEADER
              Row(
                key: _dayDropAnchor,
                children: [
                  Expanded(
                    child: Text('DayDrop', style: typography.headlineSmall),
                  ),

                  Text(
                    'DAILY QUEST',

                    style: GoogleFonts.spaceMono(
                      fontSize: 10,
                      color: colors.primary,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 14),

              // DAILY QUEST STREAM
              StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                key: ValueKey(_dayKey),
                stream: _dailyStream,

                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    final error = snapshot.error;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(error is FirebaseException
                            ? 'DayDrop unavailable (${error.code}). Check your connection or Firestore Rules.'
                            : 'DayDrop is taking too long. Check your connection.'),
                        OutlinedButton.icon(
                          onPressed: () => setState(() {
                            _dayKey = _service.todayKey;
                            _dailyStream = _service.watchDailyQuest(dateKey: _dayKey);
                          }),
                          icon: const Icon(Icons.refresh),
                          label: const Text('Retry DayDrop'),
                        ),
                      ],
                    );
                  }

                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final dateId = snapshot.data!.id;
                  if (dateId != _dayKey) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final completed = quests.any((doc) {
                    return doc.id == 'daily_$dateId' &&
                        doc.data()['status'] == 'completed';
                  });

                  String? miniStatus;
                  for (final doc in quests) {
                    if (doc.id == 'mini_$dateId') {
                      miniStatus = doc.data()['status']?.toString();
                    }
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      buildDailyCard(
                        snapshot.data!.data(),
                        completed: completed,
                      ),
                      if (!completed &&
                          snapshot.data!.data()?['activityId'] != null &&
                          snapshot.data!.data()?['accepted'] != true)
                        QuestGuidePanel(
                          key: ValueKey(snapshot.data!.data()?['activityId']),
                          activityId: snapshot.data!
                              .data()!['activityId']
                              .toString(),
                          mapsQuery:
                              snapshot.data!.data()!['mapsQuery']?.toString() ??
                              '',
                        ),
                      if (completed)
                        MiniDropCard(
                          key: ValueKey(dateId),
                          dateId: dateId,
                          status: miniStatus,
                        ),
                    ],
                  );
                },
              ),

              const SizedBox(height: 32),

              // MY QUEST GUEH
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'My Quest Gueh',

                      style: typography.headlineSmall,
                    ),
                  ),

                  IconButton(
                    tooltip: 'Create quest',

                    onPressed: _isLoading ? null : createQuest,

                    style: IconButton.styleFrom(
                      backgroundColor: colors.primary,

                      foregroundColor: colors.onPrimary,
                    ),

                    icon: const Icon(Icons.add),
                  ),
                ],
              ),

              const SizedBox(height: 10),

              Text(
                'Your story, your own missions.',

                style: typography.bodySmall,
              ),

              const SizedBox(height: 16),

              // FILTER
              buildQuestFilters(),

              const SizedBox(height: 20),


              // QUEST LIST
              if (questSnapshot.hasError)
                const Text('Gagal memuat quests.')
              else if (!questSnapshot.hasData)
                const Center(child: CircularProgressIndicator())
              else
                buildQuestList(quests.where((q) => q.data()['source'] != 'sharedLore').toList()),
              const SizedBox(height: 28),
              Row(key: _sharedAnchor, children: [
                Expanded(child: Text('SharedLore', style: typography.headlineSmall)),
                IconButton(tooltip: 'Create SharedLore',
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CastScreen(showPlans: true))),
                  icon: const Icon(Icons.add)),
              ]),
              Text('Make plans, then make them canon.', style: typography.bodySmall),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: OutlinedButton.icon(onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CastScreen(showPlans: true))), icon: const Icon(Icons.people_outline), label: const Text('Duo'))),
                const SizedBox(width: 10),
                Expanded(child: OutlinedButton.icon(onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const GroupLoreScreen())), icon: const Icon(Icons.group_outlined), label: const Text('Group'))),
              ]),
              const SizedBox(height: 12),
              UpcomingSharedLore(savedQuestIds: quests.map((q) => q.id).toSet()),
              for (final q in quests.where((q) => q.data()['source'] == 'sharedLore')) buildQuestCard(q),

              const SizedBox(height: 16),

              Text(
                'Every little adventure counts.',

                textAlign: TextAlign.center,

                style: typography.bodySmall,
              ),
            ],
          ),
        );
      },
    );
  }

  // STATISTICS CARD

  Widget buildStat(String title, int value, IconData icon) {
    final colors = Theme.of(context).colorScheme;
    final typography = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: colors.surface,

        borderRadius: BorderRadius.circular(18),
        border: dayloCherryBorder(context),
      ),

      child: Row(
        children: [
          Icon(icon, color: colors.primary, size: 24),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                Text(
                  '$value',

                  style: GoogleFonts.spaceMono(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: colors.primary,
                  ),
                ),

                Text(title, style: typography.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// CREATE QUEST DIALOG

class _QuestPhotoPreview extends StatefulWidget {
  final String canonId;
  const _QuestPhotoPreview({super.key, required this.canonId});
  @override
  State<_QuestPhotoPreview> createState() => _QuestPhotoPreviewState();
}

class _QuestPhotoPreviewState extends State<_QuestPhotoPreview> {
  late Stream<DocumentSnapshot<Map<String, dynamic>>> _stream =
      CanonService().watchCanonEvent(widget.canonId);

  @override
  void didUpdateWidget(covariant _QuestPhotoPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.canonId != widget.canonId) {
      _stream = CanonService().watchCanonEvent(widget.canonId);
    }
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
    stream: _stream,
    builder: (context, snapshot) {
      final id = snapshot.data?.data()?['photoId']?.toString() ?? '';
      if (id.isEmpty) {
        return ColoredBox(color: Theme.of(context).colorScheme.primary.withValues(alpha: .08),
          child: const Icon(Icons.image_outlined));
      }
      return CanonPhoto(photoId: id, compact: true);
    },
  );
}

class CreateQuestDialog extends StatefulWidget {
  const CreateQuestDialog({super.key});

  @override
  State<CreateQuestDialog> createState() => _CreateQuestDialogState();
}

class _CreateQuestDialogState extends State<CreateQuestDialog> {
  final _formKey = GlobalKey<FormState>();

  final _titleController = TextEditingController();

  final _descriptionController = TextEditingController();

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Create a new quest'),

      content: SingleChildScrollView(
        child: Form(
          key: _formKey,

          child: Column(
            mainAxisSize: MainAxisSize.min,

            children: [
              TextFormField(
                controller: _titleController,

                maxLength: 80,

                decoration: const InputDecoration(
                  labelText: 'Quest name',

                  hintText: 'What do you wanna do?',
                ),

                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Quest name is required.';
                  }

                  return null;
                },
              ),

              const SizedBox(height: 16),

              TextFormField(
                controller: _descriptionController,

                maxLines: 3,

                maxLength: 300,

                decoration: const InputDecoration(
                  labelText: 'Description',

                  hintText: 'A little more detail...',
                ),
              ),
            ],
          ),
        ),
      ),

      actions: [
        TextButton(
          onPressed: () {
            Navigator.pop(context);
          },

          child: const Text('Cancel'),
        ),

        TextButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) {
              return;
            }

            Navigator.pop(context, {
              'title': _titleController.text.trim(),

              'description': _descriptionController.text.trim(),
            });
          },

          child: const Text('Create Quest'),
        ),
      ],
    );
  }
}

