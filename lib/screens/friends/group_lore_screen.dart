import 'dart:async';
import '../../services/geoapify_places_service.dart';
import '../../services/shared_lore_state.dart';
import '../shared/shared_plan_fields.dart';
import '../quests/quest_detail_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../services/social_service.dart';
import '../../services/group_lore_service.dart';

class GroupLoreScreen extends StatefulWidget {
  const GroupLoreScreen({
    super.key,
    this.initialFriends = const [],
    this.initialTitle = '',
    this.viewPlanId,
  });
  final String? viewPlanId;
  final List<String> initialFriends;
  final String initialTitle;
  @override
  State<GroupLoreScreen> createState() => _GroupLoreScreenState();
}

class _GroupLoreScreenState extends State<GroupLoreScreen> {
  final _group = GroupLoreService();
  final _social = SocialService();
  late final _links = _social.watchFriends();
  late final _plans = _group.watchPlans();
  final _profiles = <String, Stream<Map<String, dynamic>?>>{};
  final _quests = <String, Stream<DocumentSnapshot<Map<String, dynamic>>>>{};
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.initialTitle);
  final _place = TextEditingController(),
      _description = TextEditingController();
  late final Set<String> _selected = widget.initialFriends.take(3).toSet();
  DateTime? _date, _end;
  DayloPlace? _selectedPlace;
  bool _busy = false;
  Timer? _scheduleTimer;

  @override
  void initState() {
    super.initState();
    _scheduleTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _scheduleTimer?.cancel();
    _title.dispose();
    _place.dispose();
    _description.dispose();
    super.dispose();
  }

  void message(String s) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s)));
    }
  }

  Future<bool> run(Future<void> Function() action, String success) async {
    if (_busy) {
      return false;
    }
    setState(() => _busy = true);
    try {
      await action().timeout(const Duration(seconds: 20));
      message(success);
      return true;
    } on TimeoutException {
      message('Connection is slow. Check the plan status before retrying.');
    } on FirebaseException catch (e) {
      message('Firestore: ${e.code}. Check connection and Rules.');
    } catch (e) {
      message(
        e is StateError ? e.message.toString() : 'Action failed. Try again.',
      );
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
    return false;
  }

  Widget name(String id) =>
      StreamBuilder<Map<String, dynamic>?>(
        stream: _profiles.putIfAbsent(id, () => _social.watchPerson(id)),
        builder: (context, s) {
          final p = s.data;
          return Text(
            id == _group.uid
                ? 'You'
                : p == null
                ? (s.connectionState == ConnectionState.waiting ? 'Lagi load profil…'
                    : s.hasError ? 'Profile unavailable (connection or Rules)' : 'Profile unavailable · ask them to sync The Cast')
                : '${p['name']} · @${p['username']}',
          );
        },
      );
  Widget panel(Widget child) => Container(
    margin: const EdgeInsets.only(bottom: 14),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(
        color: Theme.of(context).colorScheme.primary.withValues(alpha: .75),
        width: 1.3,
      ),
    ),
    child: Material(type: MaterialType.transparency, child: child),
  );
  Future<bool> ask(String title, String body) async =>
      await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(title),
          content: Text(body),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Konfirmasi'),
            ),
          ],
        ),
      ) ==
      true;
  Widget form(List<QueryDocumentSnapshot<Map<String, dynamic>>> links) {
    final friends = links
        .where((l) => l.data()['status'] == 'accepted')
        .map(
          (l) =>
              (l.data()['sender'] == _group.uid
                      ? l.data()['receiver']
                      : l.data()['sender'])
                  .toString(),
        )
        .toSet();
    final chosen = _selected.intersection(friends);
    return panel(
      Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Bikin group plan',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const Text('Pilih 2–3 teman. Nanti confirm siapa yang datang.'),
            if (friends.length < 2)
              const Text('Butuh minimal dua teman yang udah connect.'),
            if (friends.isNotEmpty)
              SizedBox(
                height: friends.length > 3 ? 144 : friends.length * 48.0,
                child: ListView.builder(
                  primary: false,
                  itemCount: friends.length,
                  itemBuilder: (context, index) {
                    final id = friends.elementAt(index);
                    return CheckboxListTile(
                      dense: true,
                      visualDensity: VisualDensity.compact,
                      contentPadding: EdgeInsets.zero,
                      title: name(id),
                      value: chosen.contains(id),
                      onChanged: _busy || (!chosen.contains(id) && chosen.length >= 3)
                          ? null
                          : (value) => setState(() {
                              if (value == true) {
                                _selected.add(id);
                              } else {
                                _selected.remove(id);
                              }
                            }),
                    );
                  },
                ),
              ),
            Text('${chosen.length}/3 teman dipilih', style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 10),
            TextFormField(
              controller: _title,
              maxLength: 80,
              decoration: const InputDecoration(labelText: 'Aktivitas *'),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Wajib diisi' : null,
            ),
            SharedPlanPlaceField(controller: _place, selected: _selectedPlace, enabled: !_busy,
              onSelected: (place) => setState(() => _selectedPlace = place)),
            TextFormField(
              controller: _description,
              maxLength: 300,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Detail plan'),
            ),
            const SizedBox(height: 8),
            SharedScheduleFields(start: _date, end: _end, enabled: !_busy,
              onChanged: (start, end) => setState(() {
                _date = start;
                _end = end;
              })),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _busy || chosen.length < 2
                  ? null
                  : () async {
                      if (!_form.currentState!.validate()) {
                        return;
                      }
                      if (_date == null || _end == null || !_date!.isAfter(DateTime.now()) || !_end!.isAfter(_date!)) {
                        message('Pilih jadwal yang belum lewat.');
                        return;
                      }
                      final saved = await run(() => _group.create(
                          friends: chosen.toList(),
                          title: _title.text,
                          location: _place.text,
                          description: _description.text,
                          date: _date!,
                          end: _end!,
                          place: _selectedPlace,
                        ), 'Group invite terkirim!');
                        if (saved && mounted) {
                          setState(() {
                            _selected.clear();
                            _title.clear();
                            _place.clear();
                            _description.clear();
                            _date = null;
                            _end = null;
                            _selectedPlace = null;
                          });
                        }
                    },
              child: const Text('Kirim invite'),
            ),
          ],
        ),
      ),
    );
  }

  Future<List<String>?> chooseAttendance(Map<String, dynamic> p) async {
    final accepted = List<String>.from(p['accepted'] as List);
    final lockedIds = { _group.uid, ...List<String>.from(p['done'] as List) };
    final selected = accepted.toSet();
    return showDialog<List<String>>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (context, update) => AlertDialog(
        title: const Text('Siapa aja yang datang?'),
        content: SingleChildScrollView(child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Pilih yang beneran datang. Mereka perlu confirm sebelum Make it Canon.'),
            for (final id in accepted)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: selected.contains(id),
                title: name(id),
                onChanged: lockedIds.contains(id) ? null : (value) => update(() {
                  if (value == true) { selected.add(id); } else { selected.remove(id); }
                }),
              ),
          ],
        )),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          TextButton(onPressed: selected.length < 2 ? null :
            () => Navigator.pop(ctx, accepted.where(selected.contains).toList()),
            child: const Text('Set complete')),
        ],
      )),
    );
  }

  Widget plan(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final p = doc.data();
    final members = List<String>.from(p['members'] as List);
    final accepted = List<String>.from(p['accepted'] as List);
    final done = List<String>.from(p['done'] as List);
    final open = p['status'] == 'open';
    final proposed = p['attendees'] is List;
    final attendees = sharedLoreAttendees(p);
    final allDone = groupLoreComplete(p);
    final date = (p['scheduledAt'] as Timestamp).toDate().toLocal();
    final end = sharedLoreEnd(p)?.toLocal();
    final ended = sharedLoreEnded(p, DateTime.now());
    final included = attendees.contains(_group.uid);
    return panel(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            p['title'].toString(),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          Text('${members.length} invited · ${sharedScheduleLabel(context, date, p['endsAt'] == null ? null : end)}'),
          if (p['location'].toString().isNotEmpty)
            Text('Where: ${p['location']}'),
          if (p['description'].toString().isNotEmpty)
            Text(p['description'].toString()),
          const Divider(),
          Text(
            !open
                ? 'Cancelled'
                : allDone
                ? 'Completed · ${attendees.length} attendees confirmed'
                : proposed
                ? 'Activity ended · ${done.length}/${attendees.length} confirmed'
                : !ended
                ? '${accepted.length}/${members.length} accepted · Upcoming'
                : 'Ready to confirm attendance',
          ),
          for (final id in members)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: name(id),
              subtitle: Text(
                done.contains(id)
                    ? 'Confirmed activity'
                    : proposed && !attendees.contains(id)
                    ? 'Not attending'
                    : proposed
                    ? 'Awaiting attendance confirmation'
                    : accepted.contains(id)
                    ? 'Accepted'
                    : 'Invitation pending',
              ),
              leading: Icon(
                done.contains(id)
                    ? Icons.check_circle_outline
                    : accepted.contains(id)
                    ? Icons.check
                    : Icons.schedule,
              ),
            ),
          if (open && !proposed && !accepted.contains(_group.uid))
            ElevatedButton(
              onPressed: _busy
                  ? null
                  : () => run(
                      () => _group.accept(doc.id),
                      'Invitation accepted.',
                    ),
              child: const Text('Accept invite'),
            ),
          if (open && !allDone && accepted.contains(_group.uid) &&
              (proposed ? included && !done.contains(_group.uid) : accepted.length >= 2))
            ElevatedButton(
              onPressed: _busy ? null : () async {
                if (!sharedLoreEnded(p, DateTime.now())) {
                  message('Set complete after the scheduled end time.');
                  return;
                }
                if (!proposed) {
                  final selected = await chooseAttendance(p);
                  if (!mounted || selected == null) return;
                  await run(() => _group.confirm(doc.id, attendees: selected),
                    'Attendance list saved. Waiting for your cast.');
                } else if (await ask('Confirm attendance?',
                    'Confirm that you joined with the listed attendees.')) {
                  await run(() => _group.confirm(doc.id), 'Attendance confirmed.');
                }
              },
              child: Text(proposed ? 'Confirm hadir' : 'Set complete'),
            ),
          if (open && proposed && !included)
            const Text('Kamu ga tercatat hadir di plan ini.'),
          if (open && proposed && included && done.contains(_group.uid) && !allDone)
            const Text('Udah confirm. Tinggal tunggu teman yang hadir.'),
          if (open && !allDone && (!proposed || included))
            TextButton(
              onPressed: _busy
                  ? null
                  : () async {
                      if (await ask(
                        'Cancel group plan?',
                        'This cancels the plan for everyone.',
                      )) {
                        await run(
                          () => _group.cancel(doc.id),
                          'Plan cancelled.',
                        );
                      }
                    },
              child: Text(
                accepted.contains(_group.uid)
                    ? 'Cancel plan'
                    : 'Decline invitation',
              ),
            ),
          if (open && allDone && included)
            StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              stream: _quests.putIfAbsent(
                doc.id,
                () => _group.questRef(doc.id).snapshots(),
              ),
              builder: (context, s) {
                if (s.hasError) {
                  return const Text('Gagal load status quest.');
                }
                if (!s.hasData) {
                  return const LinearProgressIndicator();
                }
                final q = s.data!.data();
                return ElevatedButton(
                  onPressed: _busy ? null : () async {
                    if (q?['status'] == 'completed') {
                      await openQuestDetails(context, 'shared_${doc.id}');
                      return;
                    }
                    if (q == null && !await run(() => _group.claim(doc.id), 'Quest ready to make Canon.')) return;
                    if (mounted && context.mounted) {
                      await openSharedCanon(context, 'shared_${doc.id}');
                    }
                  },
                  child: Text(
                    q == null
                        ? 'Make it Canon'
                        : q['status'] == 'completed'
                        ? 'See completed quest'
                        : 'Make it Canon',
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.viewPlanId == null ? 'Group SharedLore' : 'Detail group plan')),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              if (widget.viewPlanId == null) ...[
              Text(
                'Better together.',
                style: Theme.of(context).textTheme.headlineLarge,
              ),
              if (_busy) const LinearProgressIndicator(),
              const SizedBox(height: 16),
              StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _links,
                builder: (context, s) {
                  if (s.hasError) {
                    return const Text('Cast gagal di-load.');
                  }
                  if (!s.hasData) {
                    return const LinearProgressIndicator();
                  }
                  return form(s.data!.docs);
                },
              ),
              Text(
                'Group invitations & plans',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              ],
              if (widget.viewPlanId != null && _busy) const LinearProgressIndicator(),
              StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _plans,
                builder: (context, s) {
                  if (s.hasError) {
                    return const Text(
                      'Unable to load group plans. Publish the new Rules.',
                    );
                  }
                  if (!s.hasData) {
                    return const LinearProgressIndicator();
                  }
                  final docs = s.data!.docs.where((doc) => widget.viewPlanId == null || doc.id == widget.viewPlanId).toList()
                    ..sort(
                      (a, b) => (b.data()['scheduledAt'] as Timestamp)
                          .compareTo(a.data()['scheduledAt'] as Timestamp),
                    );
                  if (docs.isEmpty) {
                    return Text(widget.viewPlanId == null ? 'Belum ada group plan.' : 'Plan ga tersedia.');
                  }
                  return Column(children: docs.map(plan).toList());
                },
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

