import 'package:material_ui/material_ui.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';

import '../../providers/theme_provider.dart';
import '../../services/gamification_service.dart';

class MiniDropCard extends StatefulWidget {
  final String dateId;
  final String? status;
  const MiniDropCard({super.key, required this.dateId, required this.status});
  @override
  State<MiniDropCard> createState() => _MiniDropCardState();
}

class _MiniDropCardState extends State<MiniDropCard> {
  bool _busy = false;
  static const _missions = [
    [
      'Find something beautiful',
      'Step outside and photograph one detail you usually overlook.',
    ],
    [
      'Five-minute fresh air',
      'Spend five minutes outdoors without scrolling. Photograph something you notice.',
    ],
    [
      'Tiny color hunt',
      'Find an interesting color outside and capture it in a photo.',
    ],
    [
      'Look up!',
      'Take a short outdoor break and photograph the sky or an interesting view.',
    ],
  ];
  List<String> get _mission {
    final date = DateTime.tryParse(widget.dateId);
    return _missions[(date?.day ?? 0) % _missions.length];
  }

  String get _today {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  Future<void> _accept() async {
    if (_busy || widget.status != null || widget.dateId != _today) {
      return;
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return;
    }
    final dateId = widget.dateId;
    final mission = _mission;
    final db = FirebaseFirestore.instance;
    final quests = db.collection('users').doc(user.uid).collection('quests');
    final daily = quests.doc('daily_$dateId');
    final mini = quests.doc('mini_$dateId');
    setState(() => _busy = true);
    try {
      await db
          .runTransaction((tx) async {
            final parent = (await tx.get(daily)).data();
            final existing = await tx.get(mini);
            if (existing.exists) {
              return;
            }
            if (parent?['status'] != 'completed' ||
                parent?['source'] != 'dayDrop') {
              throw StateError('Complete DayDrop first.');
            }
            tx.set(mini, {
              'title': mission[0],
              'description': mission[1],
              'source': 'miniDrop',
              'category': 'photography',
              'dailyDate': dateId,
              'status': 'active',
              'people': 1,
              'duration': '5 - 10 minutes',
              'minCost': 0,
              'maxCost': 0,
              'createdAt': FieldValue.serverTimestamp(),
            });
          })
          .timeout(const Duration(seconds: 25));
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('MiniDrop accepted! Cek My Quest Gueh.'),
        ),
      );
    } catch (e) {
      debugPrint('MiniDrop error: $e');
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e is FirebaseException
                ? 'Firestore: ${e.code}'
                : 'Check quest status and connection before retrying.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.dateId != _today) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final cherry =
        context.watch<ThemeProvider>().currentTheme == DayloTheme.cherryCrush;
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: cherry
                ? const Color(0xFFD84A73)
                : c.onSurface.withValues(alpha: 0.15),
            width: cherry ? 1.4 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.auto_awesome, color: c.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text('MiniDrop.', style: theme.textTheme.titleLarge),
                ),
                Text('+${GameStats.pointsForSource('miniDrop')} LP'),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              "\u2728 ${_mission[0]}",
              /* DAYLO_MINI_EMOJI */ style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Text(_mission[1]),
            const SizedBox(height: 10),
            Text(
              '5 - 10 minutes · FREE · Solo',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: _busy || widget.status != null ? null : _accept,
              child: Text(
                _busy
                    ? 'Saving...'
                    : widget.status == 'completed'
                    ? 'MiniDrop Completed!'
                    : widget.status != null
                    ? 'MiniDrop Accepted!'
                    : 'Accept MiniDrop',
              ),
            ),
            if (widget.status == 'active') ...[
              const SizedBox(height: 8),
              const Text(
                'Find your bonus quest in My Quest Gueh. Photo required.',
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
