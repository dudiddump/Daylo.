import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/quest_service.dart';
import '../../services/canon_service.dart';
import '../../services/timeline_import_service.dart';
import '../../core/constants/activity_presentation.dart';
import '../footprint/footprint_screen.dart';
import '../../core/theme/cherry_outline.dart';

class PlotDayDrop extends StatefulWidget {
  final VoidCallback onOpen;
  final bool completed;
  const PlotDayDrop({super.key, required this.onOpen, this.completed = false});
  @override
  State<PlotDayDrop> createState() => _PlotDayDropState();
}

class _PlotDayDropState extends State<PlotDayDrop> {
  final _service = QuestService();
  late String _day = _service.todayKey;
  late Stream<DocumentSnapshot<Map<String, dynamic>>> _daily = _service.watchDailyQuest(dateKey: _day);
  Timer? _timer;
  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted && _day != _service.todayKey) {
        setState(() {
          _day = _service.todayKey;
          _daily = _service.watchDailyQuest(dateKey: _day);
        });
      }
    });
  }
  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) => StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
    key: ValueKey(_day),
    stream: _daily,
    builder: (context, snapshot) {
      final data = snapshot.data?.id == _day ? snapshot.data?.data() : null;
      final accepted = data?['accepted'] == true;
      final theme = Theme.of(context);
      final c = theme.colorScheme;
      final revealed = data != null;
      final title = revealed ? dayloDataTitle(data) : 'Unlock DayDrop kamu';
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: c.primary,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(widget.completed ? 'Done hari ini' : accepted ? 'Ready buat jalan' : 'DayDrop hari ini',
              style: theme.textTheme.labelMedium?.copyWith(color: c.onPrimary))),
            Icon(widget.completed ? Icons.check_circle_outline : Icons.bolt_outlined, color: c.onPrimary, size: 20),
          ]),
          const SizedBox(height: 10),
          Text(title, style: theme.textTheme.titleLarge?.copyWith(color: c.onPrimary)),
          const SizedBox(height: 6),
          Text(snapshot.hasError ? 'DayDrop gagal di-load.' : widget.completed
            ? 'Hari ini udah Canon! Nikmatin sisa harimu.'
            : revealed
              ? dayloDataDescription(data, fallback: 'Jalanin sesuai pace kamu.')
              : 'Pause scroll dulu, cari momen baru.',
            style: theme.textTheme.bodyMedium?.copyWith(color: c.onPrimary)),
          if (revealed && !widget.completed && data['duration'] != null) ...[
            const SizedBox(height: 8),
            Text(data['duration']?.toString() ?? '', style: theme.textTheme.bodySmall?.copyWith(color: c.onPrimary)),
          ],
          const SizedBox(height: 12),
          SizedBox(width: double.infinity, child: ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: c.surface, foregroundColor: c.onSurface),
            onPressed: snapshot.hasError ? () => setState(() {
              _day = _service.todayKey;
              _daily = _service.watchDailyQuest(dateKey: _day);
            }) : widget.onOpen,
            child: Text(snapshot.hasError ? 'Coba DayDrop lagi' : widget.completed ? 'Lihat quest gueh' : accepted ? 'Lanjut DayDrop' : revealed ? 'Cek DayDrop' : 'Pilih quest hari ini'),
          )),
        ]),
      );
    },
  );
}

class PlotFootprint extends StatefulWidget {
  const PlotFootprint({super.key});
  @override
  State<PlotFootprint> createState() => _PlotFootprintState();
}

class _PlotFootprintState extends State<PlotFootprint> {
  late final _canon = CanonService();
  late final _uid = _canon.uid;
  late final _events = _canon.watchCanonEvents();
  late Future<Map<String, int>?> _timeline = TimelineImportService.read(_uid);
  StreamSubscription<Map<String, int>?>? _timelineSub;

  @override
  void initState() {
    super.initState();
    _timelineSub = TimelineImportService.changes(_uid).listen((summary) {
      if (mounted) setState(() => _timeline = Future.value(summary));
    });
  }

  @override
  void dispose() {
    _timelineSub?.cancel();
    super.dispose();
  }

  Future<void> _openFootprint() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const FootprintScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _events,
      builder: (context, snapshot) {
        final groups = <String>{};
        var visits = 0;
        for (final doc in snapshot.data?.docs ?? <QueryDocumentSnapshot<Map<String, dynamic>>>[]) {
          final data = doc.data();
          final location = data['location']?.toString().trim() ?? '';
          if (location.isEmpty) {
            continue;
          }
          visits++;
          final id = data['placeId']?.toString().trim() ?? '';
          groups.add(id.isEmpty ? 'name:${location.replaceAll(RegExp(r'\s+'), ' ').toLowerCase()}' : 'id:$id');
        }
        final ready = snapshot.hasData && !snapshot.hasError;
        return Card(
          margin: EdgeInsets.zero,
          color: theme.colorScheme.surface,
          shape: dayloCherryCardShape(context),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: _openFootprint,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(children: [
                    Expanded(child: Text('The Footprint', style: theme.textTheme.titleLarge)),
                    const Icon(Icons.chevron_right),
                  ]),
                  const SizedBox(height: 12),
                  FutureBuilder<Map<String, int>?>(
                    future: _timeline,
                    builder: (context, timelineSnapshot) {
                      final imported = timelineSnapshot.connectionState ==
                                  ConnectionState.done &&
                              !timelineSnapshot.hasError
                          ? timelineSnapshot.data
                          : null;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            imported == null ? 'DAYLO visits' : 'Google Maps Timeline · Imported',
                            style: theme.textTheme.labelMedium,
                          ),
                          const SizedBox(height: 6),
                          Row(children: [
                            Expanded(child: _number(
                              context,
                              imported != null
                                  ? '${imported['places']}'
                                  : (ready ? '${groups.length}' : '–'),
                              'Places visited',
                            )),
                            Expanded(child: _number(
                              context,
                              imported != null
                                  ? '${imported['visits']}'
                                  : (ready ? '$visits' : '–'),
                              'Total visits',
                            )),
                          ]),
                          if (imported != null && ready) ...[
                            const SizedBox(height: 8),
                            Text(
                              'DAYLO · ${groups.length} places · $visits visits',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  Text('Lihat detail · Import Timeline', style: theme.textTheme.bodySmall),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
  Widget _number(BuildContext context, String n, String label) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(n, style: Theme.of(context).textTheme.headlineMedium),
      Text(label, style: Theme.of(context).textTheme.bodySmall),
    ],
  );
}

