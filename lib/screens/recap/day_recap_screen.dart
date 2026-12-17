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

class DayRecapScreen extends StatefulWidget {
  const DayRecapScreen({super.key});
  @override
  State<DayRecapScreen> createState() => _DayRecapScreenState();
}

class _DayRecapScreenState extends State<DayRecapScreen> {
  late Stream<QuerySnapshot<Map<String, dynamic>>> _quests;
  late Stream<QuerySnapshot<Map<String, dynamic>>> _memories;
  DateTime _date = DateUtils.dateOnly(DateTime.now());

  @override
  void initState() {
    super.initState();
    _loadDate();
  }

  void _loadDate() {
    final start = Timestamp.fromDate(_date);
    final end = Timestamp.fromDate(DateTime(_date.year, _date.month, _date.day + 1));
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
    _date = DateUtils.dateOnly(value);
    _loadDate();
  });

  bool _onDate(dynamic stamp) =>
      stamp is Timestamp &&
      DateUtils.isSameDay(stamp.toDate().toLocal(), _date);

  void _move(int days) {
    final next = DateTime(_date.year, _date.month, _date.day + days);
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
              fontSize: 22,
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
    final date = MaterialLocalizations.of(context).formatFullDate(_date);
    final text = [
      'DAYLO. · DayRecap',
      date,
      '${docs.length} quests · +$points LorePoints',
      '',
      for (final doc in docs) dayloDataTitle(doc.data()),
      '',
      'Stop scrolling. Go strolling.',
    ].join('\n');
    final box = context.findRenderObject();
    final origin = box is RenderBox && box.hasSize
        ? box.localToGlobal(Offset.zero) & box.size : null;
    try {
      await SharePlus.instance.share(ShareParams(
        text: text, title: 'My DayRecap',
        sharePositionOrigin: origin,
      ));
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: text));
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('DayRecap copied. Paste it into your preferred app.')),
      );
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
    final today = DateUtils.isSameDay(_date, DateTime.now());
    return Scaffold(
      appBar: AppBar(title: const Text('DayRecap')),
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
                Text('DayRecap.', style: theme.textTheme.headlineLarge),
                const SizedBox(height: 8),
                const Text('Look at all the things you did offline.'),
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
                            '${today ? "Today · " : ""}${_date.day}/${_date.month}/${_date.year}',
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
                        const SizedBox(height: 12),
                        OutlinedButton.icon(onPressed: docs.isEmpty ? null : () => _shareRecap(docs, stats.points),
                          icon: const Icon(Icons.share_outlined), label: const Text('Share DayRecap')),
                        const SizedBox(height: 24),
                        Text(
                          'What you did',
                          style: theme.textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 12),
                        if (docs.isEmpty)
                          _card(
                            const Text('No completed quests for this day yet.'),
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
                        const Text('No saved memories for this day.'),
                      );
                    }
                    return Column(
                      children: docs.map((d) {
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
                      }).toList(),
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
