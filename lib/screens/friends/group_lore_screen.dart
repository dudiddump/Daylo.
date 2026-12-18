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
  DateTime? _date;
  bool _busy = false;
  @override
  void dispose() {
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

  Future<void> run(Future<void> Function() action, String success) async {
    if (_busy) {
      return;
    }
    setState(() => _busy = true);
    try {
      await action();
      message(success);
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
  }

  Future<void> chooseDate() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _date ?? now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 2),
    );
    if (date == null || !mounted) {
      return;
    }
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(
        _date ?? now.add(const Duration(minutes: 10)),
      ),
    );
    if (time == null || !mounted) {
      return;
    }
    setState(
      () => _date = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      ),
    );
  }

  String dateLabel(DateTime date) =>
      '${date.day}/${date.month}/${date.year} ${TimeOfDay.fromDateTime(date).format(context)}';
  Widget name(String id) =>
      StreamBuilder<Map<String, dynamic>?>(
        stream: _profiles.putIfAbsent(id, () => _social.watchPerson(id)),
        builder: (context, s) {
          final p = s.data;
          return Text(
            id == _group.uid
                ? 'You'
                : p == null
                ? 'Cast member (profile not synced)'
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
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Confirm'),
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
              'New group plan',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const Text('Choose 2–3 friends. Everyone must accept and confirm.'),
            if (friends.length < 2)
              const Text('You need at least two accepted friends.'),
            for (final id in friends)
              CheckboxListTile(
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
              ),
            TextFormField(
              controller: _title,
              maxLength: 80,
              decoration: const InputDecoration(labelText: 'Activity *'),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Required' : null,
            ),
            TextFormField(
              controller: _place,
              maxLength: 100,
              decoration: const InputDecoration(labelText: 'Place'),
            ),
            TextFormField(
              controller: _description,
              maxLength: 300,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Plan details'),
            ),
            TextButton.icon(
              onPressed: _busy ? null : chooseDate,
              icon: const Icon(Icons.calendar_today_outlined),
              label: Text(
                _date == null ? 'Choose date and time *' : dateLabel(_date!),
              ),
            ),
            ElevatedButton(
              onPressed: _busy || chosen.length < 2
                  ? null
                  : () async {
                      if (!_form.currentState!.validate()) {
                        return;
                      }
                      if (_date == null || !_date!.isAfter(DateTime.now())) {
                        message('Choose a future date and time.');
                        return;
                      }
                      await run(() async {
                        await _group.create(
                          friends: chosen.toList(),
                          title: _title.text,
                          location: _place.text,
                          description: _description.text,
                          date: _date!,
                        );
                        if (mounted) {
                          setState(() {
                            _selected.clear();
                            _title.clear();
                            _place.clear();
                            _description.clear();
                            _date = null;
                          });
                        }
                      }, 'Group invitations sent!');
                    },
              child: const Text('Send invitations'),
            ),
          ],
        ),
      ),
    );
  }

  Widget plan(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final p = doc.data();
    final members = List<String>.from(p['members'] as List);
    final accepted = List<String>.from(p['accepted'] as List);
    final done = List<String>.from(p['done'] as List);
    final open = p['status'] == 'open';
    final allAccepted = accepted.toSet().containsAll(members);
    final allDone = done.toSet().containsAll(members);
    final date = (p['scheduledAt'] as Timestamp).toDate().toLocal();
    return panel(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            p['title'].toString(),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          Text('${members.length} people · ${dateLabel(date)}'),
          if (p['location'].toString().isNotEmpty)
            Text('Where: ${p['location']}'),
          if (p['description'].toString().isNotEmpty)
            Text(p['description'].toString()),
          const Divider(),
          Text(
            !open
                ? 'Cancelled'
                : allDone
                ? 'Everyone confirmed!'
                : allAccepted
                ? 'All accepted'
                : 'Waiting for invitations',
          ),
          for (final id in members)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: name(id),
              subtitle: Text(
                done.contains(id)
                    ? 'Confirmed activity'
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
          if (open && !accepted.contains(_group.uid))
            ElevatedButton(
              onPressed: _busy
                  ? null
                  : () => run(
                      () => _group.accept(doc.id),
                      'Invitation accepted.',
                    ),
              child: const Text('Accept invitation'),
            ),
          if (open && allAccepted && !done.contains(_group.uid))
            ElevatedButton(
              onPressed: _busy
                  ? null
                  : () async {
                      if (DateTime.now().isBefore(date)) {
                        message('Confirm after the scheduled time.');
                        return;
                      }
                      if (await ask(
                        'Activity done?',
                        'Confirm only if you actually joined.',
                      )) {
                        await run(
                          () => _group.confirm(doc.id),
                          'Activity confirmed.',
                        );
                      }
                    },
              child: const Text('I joined the activity'),
            ),
          if (open && !allDone)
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
          if (open && allDone)
            StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              stream: _quests.putIfAbsent(
                doc.id,
                () => _group.questRef(doc.id).snapshots(),
              ),
              builder: (context, s) {
                if (s.hasError) {
                  return const Text('Unable to load quest status.');
                }
                if (!s.hasData) {
                  return const LinearProgressIndicator();
                }
                final q = s.data!.data();
                return ElevatedButton(
                  onPressed: _busy ? null : q != null
                      ? () => openQuestDetails(context, 'shared_${doc.id}')
                      : () => run(
                          () => _group.claim(doc.id),
                          'Added to My Quest Gueh.',
                        ),
                  child: Text(
                    q == null
                        ? 'Add to My Quest Gueh · +40 LP after Canon'
                        : q['status'] == 'completed'
                        ? 'See completed quest'
                        : 'See quest',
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
    appBar: AppBar(title: Text(widget.viewPlanId == null ? 'Group SharedLore' : 'Group plan details')),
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
                    return const Text('Unable to load your cast.');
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
                    return Text(widget.viewPlanId == null ? 'No group plans yet.' : 'Plan unavailable.');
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

