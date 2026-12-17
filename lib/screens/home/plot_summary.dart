import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/quest_service.dart';
import '../../services/canon_service.dart';
import '../../core/constants/activity_presentation.dart';
import '../footprint/footprint_screen.dart';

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
  late Stream<DocumentSnapshot<Map<String, dynamic>>> _daily = _service.watchDailyQuest();
  Timer? _timer;
  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted && _day != _service.todayKey) {
        setState(() {
          _day = _service.todayKey;
          _daily = _service.watchDailyQuest();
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
    stream: _daily,
    builder: (context, snapshot) {
      final data = snapshot.data?.data();
      final accepted = data?['accepted'] == true;
      return Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(accepted ? dayloDataTitle(data) : 'A little adventure awaits.',
                style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 6),
              Text(snapshot.hasError ? 'Unable to load DayDrop.' : accepted
                ? (widget.completed ? 'Today is canon!' : 'Your accepted DayDrop is ready in Quests.')
                : 'Discover something outside your routine.'),
              const SizedBox(height: 12),
              ElevatedButton(onPressed: widget.onOpen,
                child: Text(accepted ? 'Open my DayDrop' : 'Explore my quests')),
            ],
          ),
        ),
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
  late final _events = CanonService().watchCanonEvents();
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
          if (location.isEmpty) continue;
          visits++;
          final id = data['placeId']?.toString().trim() ?? '';
          groups.add(id.isEmpty ? 'name:${location.replaceAll(RegExp(r'\s+'), ' ').toLowerCase()}' : 'id:$id');
        }
        final ready = snapshot.hasData && !snapshot.hasError;
        return Card(
          margin: EdgeInsets.zero,
          child: InkWell(
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const FootprintScreen())),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(children: [
                    Expanded(child: Text('The Footprint', style: theme.textTheme.titleLarge)),
                    const Icon(Icons.chevron_right),
                  ]),
                  const SizedBox(height: 16),
                  Row(children: [
                    Expanded(child: _number(context, ready ? '${groups.length}' : '–', 'Places visited')),
                    Expanded(child: _number(context, ready ? '$visits' : '–', 'Total visits')),
                  ]),
                  const SizedBox(height: 10),
                  Text('See details · Import Timeline', style: theme.textTheme.bodySmall),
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
