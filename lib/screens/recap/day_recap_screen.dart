import '../../core/constants/activity_presentation.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';

import '../../providers/theme_provider.dart';
import '../../services/gamification_service.dart';
import '../../services/quest_service.dart';
import '../../services/canon_service.dart';
import '../../services/vault_service.dart';
import '../vault/lore_vault_screen.dart';
import 'recap_image.dart';

class DayRecapScreen extends StatefulWidget {
  final bool weekly;
  const DayRecapScreen({super.key, this.weekly = false});
  @override
  State<DayRecapScreen> createState() => _DayRecapScreenState();
}

class _DayRecapScreenState extends State<DayRecapScreen> {
  bool _sharing = false;
  late Stream<QuerySnapshot<Map<String, dynamic>>> _quests;
  late Stream<QuerySnapshot<Map<String, dynamic>>> _memories;
  late DateTime _date = _periodStart(DateTime.now());
  String get _title => widget.weekly ? 'Weekly Recap' : 'DayRecap';
  DateTime _periodStart(DateTime value) => widget.weekly ? GameStats.weekStart(value) : DateUtils.dateOnly(value);
  DateTime get _end => DateTime(_date.year, _date.month, _date.day + (widget.weekly ? 7 : 1));
  String _periodLabel(BuildContext context) {
    final local = MaterialLocalizations.of(context);
    if (!widget.weekly) return local.formatMediumDate(_date);
    final last = DateTime(_date.year, _date.month, _date.day + 6);
    return '${local.formatMediumDate(_date)} – ${local.formatMediumDate(last)}';
  }

  @override
  void initState() {
    super.initState();
    _loadDate();
  }

  void _loadDate() {
    final start = Timestamp.fromDate(_date);
    final end = Timestamp.fromDate(_end);
    _quests = QuestService().questsRef
        .where('completedAt', isGreaterThanOrEqualTo: start)
        .where('completedAt', isLessThan: end)
        .snapshots();
    _memories = CanonService().canonRef
        .where('completedAt', isGreaterThanOrEqualTo: start)
        .where('completedAt', isLessThan: end)
        .orderBy('completedAt', descending: true)
        .snapshots();
  }

  void _selectDate(DateTime value) => setState(() {
    _date = _periodStart(value);
    _loadDate();
  });

  bool _onDate(dynamic stamp) {
    if (stamp is! Timestamp) return false;
    final date = stamp.toDate().toLocal();
    return !date.isBefore(_date) && date.isBefore(_end) && !date.isAfter(DateTime.now());
  }

  void _move(int days) {
    final next = DateTime(_date.year, _date.month, _date.day + days * (widget.weekly ? 7 : 1));
    if (!next.isBefore(DateTime(2020)) &&
        !next.isAfter(DateUtils.dateOnly(DateTime.now()))) {
      _selectDate(next);
    }
  }

  Future<void> _pickDate() async {
    final result = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (mounted && result != null) _selectDate(result);
  }

  Widget _card(Widget child) {
    final colors = Theme.of(context).colorScheme;
    final cherry =
        context.watch<ThemeProvider>().currentTheme == DayloTheme.cherryCrush;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: cherry
              ? const Color(0xFFD84A73)
              : colors.onSurface.withValues(alpha: 0.12),
          width: cherry ? 1.4 : 1,
        ),
      ),
      child: Material(type: MaterialType.transparency, child: child),
    );
  }

  Widget _stat(String label, int value, IconData icon) => Expanded(
    child: _card(
      Column(
        children: [
          Icon(icon, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 8),
          Text(
            '$value',
            style: GoogleFonts.spaceMono(
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            label,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    ),
  );

  Future<void> _shareRecap(List<QueryDocumentSnapshot<Map<String, dynamic>>> docs, int points) async {
    if (_sharing) return;
    final date = _periodLabel(context);
    final colors = Theme.of(context).colorScheme;
    final shared = docs.where((d) => d.data()['source'] == 'sharedLore').length;
    final types = docs.map((d) => d.data()['activityId']?.toString() ?? '')
        .where((id) => id.isNotEmpty).toSet().length;
    final text = 'DAYLO. · $_title\n$date\n${docs.length} quests · +$points LorePoints\n$shared shared quests\nStop scrolling. Go strolling.';
    final box = context.findRenderObject();
    final origin = box is RenderBox && box.hasSize
        ? box.localToGlobal(Offset.zero) & box.size : null;
    setState(() => _sharing = true);
    try {
      TextStyle? displayStyle;
      TextStyle? bodyStyle;
      try {
        displayStyle = GoogleFonts.sora(fontWeight: FontWeight.w800);
        bodyStyle = GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w500);
        await GoogleFonts.pendingFonts([displayStyle, bodyStyle])
            .timeout(const Duration(seconds: 8));
      } catch (_) {
        // Offline export still works with the platform font.
        displayStyle = null;
        bodyStyle = null;
      }
      if (!mounted) return;
      final bytes = await renderRecapImage(colors: colors, title: _title, period: date,
        quests: docs.length, points: points, shared: shared, types: types,
        displayStyle: displayStyle, bodyStyle: bodyStyle);
      if (!mounted) return;
      // Preview before sending. Private photos, stories and place names stay out.
      final send = await showDialog<bool>(context: context, builder: (dialogContext) => AlertDialog(
        title: const Text('Share recap'),
        content: SizedBox(width: 290, child: SingleChildScrollView(
          child: Image.memory(bytes, fit: BoxFit.contain),
        )),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          TextButton(onPressed: () async {
            await Clipboard.setData(ClipboardData(text: text));
            if (dialogContext.mounted) Navigator.pop(dialogContext, false);
            if (mounted) ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Recap text copied.')));
          }, child: const Text('Copy text')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Share image')),
        ],
      ));
      if (send != true || !mounted) return;
      await SharePlus.instance.share(ShareParams(
        files: [XFile.fromData(bytes, mimeType: 'image/png', name: 'DAYLO-recap.png')],
        fileNameOverrides: const ['DAYLO-recap.png'],
        title: 'My $_title', sharePositionOrigin: origin,
        downloadFallbackEnabled: true,
      ));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not share recap. Try again.')));
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  String _source(dynamic value) => switch (value) {
    'miniDrop' => 'MiniDrop',
    'dayDrop' => 'DayDrop',
    'outside' => 'The Outside',
    'sharedLore' => 'SharedLore',
    _ => 'My Quest Gueh',
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final today = DateUtils.isSameDay(_date, _periodStart(DateTime.now()));
    return Scaffold(
      appBar: AppBar(title: Text(_title)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView(
              padding: const EdgeInsets.all(22),
              children: [
                Text(
                  'YOUR LITTLE WINS',
                  style: GoogleFonts.spaceMono(
                    fontSize: 11,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 10),
                Text('$_title.', style: theme.textTheme.headlineLarge),
                const SizedBox(height: 8),
                Text(widget.weekly ? 'Look back at the moments you made time for.' : 'Look at all the things you did offline.'),
                const SizedBox(height: 24),
                _card(
                  Row(
                    children: [
                      IconButton(
                        onPressed: () => _move(-1),
                        icon: const Icon(Icons.chevron_left),
                      ),
                      Expanded(
                        child: TextButton(
                          onPressed: _pickDate,
                          child: Text(
                            _periodLabel(context),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: today ? null : () => _move(1),
                        icon: const Icon(Icons.chevron_right),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: _quests,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return _card(
                        const Text('Could not load quests. Check your connection and try again.'),
                      );
                    }
                    if (!snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final docs = snapshot.data!.docs
                        .where((d) => d.data()['status'] == 'completed' && _onDate(d.data()['completedAt']))
                        .toList();
                    docs.sort(
                      (a, b) => (b.data()['completedAt'] as Timestamp)
                          .toDate()
                          .compareTo(
                            (a.data()['completedAt'] as Timestamp).toDate(),
                          ),
                    );
                    final stats = GameStats.fromQuests(
                      docs.map((d) => d.data()),
                      DateTime.now(),
                    );
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            _stat(
                              'Quests done',
                              docs.length,
                              Icons.check_circle_outline,
                            ),
                            const SizedBox(width: 8),
                            _stat(
                              'LorePoints',
                              stats.points,
                              Icons.auto_awesome,
                            ),
                          ],
                        ),
                        if (widget.weekly) ...[
                          const SizedBox(height: 8),
                          Row(children: [
                            _stat('Shared quests', docs.where((d) => d.data()['source'] == 'sharedLore').length, Icons.people_outline),
                            const SizedBox(width: 8),
                            _stat('Activity types', docs.map((d) => d.data()['activityId']?.toString() ?? '').where((id) => id.isNotEmpty).toSet().length, Icons.explore_outlined),
                          ]),
                        ],
                        const SizedBox(height: 12),
                        OutlinedButton.icon(onPressed: docs.isEmpty || _sharing ? null : () => _shareRecap(docs, stats.points),
                          icon: const Icon(Icons.share_outlined), label: Text(_sharing ? 'Preparing recap…' : 'Share $_title')),
                        const SizedBox(height: 24),
                        Text(
                          'What you did',
                          style: theme.textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 12),
                        if (docs.isEmpty)
                          _card(
                            Text(widget.weekly ? 'No completed quests for this week yet. Start when you’re ready.' : 'No completed quests for this day yet.'),
                          ),
                        ...docs.map(
                          (d) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _card(
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: Icon(
                                  Icons.check_circle_outline,
                                  color: theme.colorScheme.primary,
                                ),
                                title: Text(dayloDataTitle(d.data())),
                                subtitle: Text(_source(d.data()['source'])),
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 24),
                Text('Memories', style: theme.textTheme.headlineSmall),
                const SizedBox(height: 12),
                StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: _memories,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return _card(const Text('Could not load memories.'));
                    }
                    if (!snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final docs = snapshot.data!.docs
                        .where((d) => _onDate(d.data()['completedAt']))
                        .toList();
                    if (docs.isEmpty) {
                      return _card(
                        Text(widget.weekly ? 'No saved memories for this week.' : 'No saved memories for this day.'),
                      );
                    }
                    final places = <String>{};
                    for (final doc in docs) {
                      final data = doc.data();
                      final name = data['location']?.toString().trim() ?? '';
                      if (name.isEmpty) continue;
                      final id = data['placeId']?.toString().trim() ?? '';
                      places.add(id.isEmpty ? name.toLowerCase().replaceAll(RegExp(r'\s+'), ' ') : 'id:$id');
                    }
                    return Column(
                      children: [
                        if (widget.weekly) ...[
                          _card(Row(children: [
                            Icon(Icons.place_outlined, color: theme.colorScheme.secondary),
                            const SizedBox(width: 12),
                            Expanded(child: Text('${places.length} distinct saved places', style: theme.textTheme.titleMedium)),
                          ])),
                          const SizedBox(height: 12),
                        ],
                        ...docs.map((d) {
                        final data = d.data();
                        final mood =
                            VaultService.moods[data['mood']?.toString()];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: InkWell(
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => LoreCardScreen(canonId: d.id),
                              ),
                            ),
                            child: _card(
                              Row(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: SizedBox(
                                      width: 78,
                                      height: 78,
                                      child: CanonPhoto(
                                        photoId:
                                            data['photoId']?.toString() ?? '',
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          data['title']?.toString() ?? 'Memory',
                                          style: theme.textTheme.titleMedium,
                                        ),
                                        if ((data['location']?.toString() ?? '')
                                            .isNotEmpty)
                                          Text(data['location'].toString()),
                                        if ((data['story']?.toString() ?? '')
                                            .isNotEmpty)
                                          Text(
                                            data['story'].toString(),
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        if (mood != null)
                                          Text(
                                            mood,
                                            style: theme.textTheme.bodySmall,
                                          ),
                                      ],
                                    ),
                                  ),
                                  const Icon(Icons.chevron_right),
                                ],
                              ),
                            ),
                          ),
                        );
                      }),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

