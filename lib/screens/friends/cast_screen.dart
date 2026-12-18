import '../quests/quest_detail_screen.dart';
import 'group_lore_screen.dart';

import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';

import '../../providers/theme_provider.dart';
import '../../services/social_service.dart';

typedef SocialDoc = QueryDocumentSnapshot<Map<String, dynamic>>;

class CastScreen extends StatefulWidget {
  const CastScreen({
    super.key,
    this.showPlans = false,
    this.initialFriend,
    this.initialTitle,
    this.viewPlanId,
  });
  final String? viewPlanId;
  final String? initialFriend;
  final String? initialTitle;
  final bool showPlans;
  @override
  State<CastScreen> createState() => _CastScreenState();
}

class _CastScreenState extends State<CastScreen> {
  final _service = SocialService();
  final _search = TextEditingController();
  late final _me = _service.watchMe();
  late final _friends = _service.watchFriends();
  late final _plans = _service.watchPlans();
  final _profiles = <String, Stream<Map<String, dynamic>?>>{};
  final _questStreams =
      <String, Stream<DocumentSnapshot<Map<String, dynamic>>>>{};
  List<SocialDoc> _results = [];
  bool _busy = false, _searched = false;
  late bool _showPlans = widget.showPlans;

  @override
  void initState() {
    super.initState();
    final friend = widget.initialFriend;
    if (friend != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          createPlan(friend, title: widget.initialTitle ?? '');
        }
      });
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void message(String text) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    }
  }

  Future<void> act(Future<void> Function() action, [String? success]) async {
    if (_busy) {
      return;
    }
    setState(() => _busy = true);
    try {
      await action();
      if (success != null) {
        message(success);
      }
    } on FirebaseException catch (e) {
      message(
        'Firestore: ${e.code}. Check connection, Rules or existing request.',
      );
    } catch (e) {
      message(
        e is StateError
            ? e.message.toString()
            : 'Something went wrong. Try again.',
      );
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> search() async {
    if (_search.text.trim().replaceFirst(RegExp(r'^@'), '').length < 2) {
      message('Type at least 2 characters.');
      return;
    }
    FocusScope.of(context).unfocus();
    await act(() async {
      final result = await _service.search(_search.text);
      if (mounted) {
        setState(() {
          _results = result;
          _searched = true;
        });
      }
    });
  }

  Widget panel(Widget child) {
    final colors = Theme.of(context).colorScheme;
    final cherry =
        context.watch<ThemeProvider>().currentTheme == DayloTheme.cherryCrush;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: cherry
              ? const Color(0xFFD84A73)
              : colors.onSurface.withValues(alpha: .12),
          width: cherry ? 1.4 : 1,
        ),
      ),
      child: Material(type: MaterialType.transparency, child: child),
    );
  }

  String other(Map<String, dynamic> data) =>
      (data['sender'] == _service.uid ? data['receiver'] : data['sender'])
          .toString();
  Widget person(
    String id,
  ) => StreamBuilder<Map<String, dynamic>?>(
    stream: _profiles.putIfAbsent(id, () => _service.watchPerson(id)),
    builder: (context, snap) {
      final data = snap.data;
      if (data == null) {
        return Text(snap.connectionState == ConnectionState.waiting ? 'Loading cast member…' : 'Profile not synced yet');
      }
      final username = data['username']?.toString() ?? '';
      final name = data['name']?.toString() ?? username;
      final initial = name.isEmpty ? '?' : name.substring(0, 1).toUpperCase();
      MemoryImage? photo;
      final encoded = data['avatarBase64'];
      if (encoded is String && encoded.isNotEmpty && encoded.length <= 60000) {
        try {
          photo = MemoryImage(base64Decode(encoded));
        } catch (_) {
          photo = null;
        }
      }
      return ListTile(
        contentPadding: EdgeInsets.zero,
        leading: CircleAvatar(
          backgroundImage: photo,
          child: photo == null ? Text(initial) : null,
        ),
        title: Text(name, style: Theme.of(context).textTheme.titleMedium),
        subtitle: Text('@$username'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => Scaffold(
            appBar: AppBar(title: const Text('The Cast')),
            body: SafeArea(child: Center(child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Center(child: CircleAvatar(radius: 48, backgroundImage: photo,
                    child: photo == null ? Text(initial, style: const TextStyle(fontSize: 32)) : null)),
                  const SizedBox(height: 16),
                  Text(name, textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineMedium),
                  Text('@$username', textAlign: TextAlign.center),
                  const SizedBox(height: 24),
                  Row(children: [
                    Expanded(child: panel(Column(children: [
                      Icon(Icons.auto_awesome, color: Theme.of(context).colorScheme.primary),
                      const SizedBox(height: 8),
                      Text(data['level']?.toString() ?? '–', style: Theme.of(context).textTheme.headlineMedium),
                      const Text('Level'),
                    ]))),
                    const SizedBox(width: 10),
                    Expanded(child: panel(Column(children: [
                      Icon(Icons.emoji_events_outlined, color: Theme.of(context).colorScheme.primary),
                      const SizedBox(height: 8),
                      Text(data['canonCount']?.toString() ?? '–', style: Theme.of(context).textTheme.headlineMedium),
                      const Text('Canon Events'),
                    ]))),
                  ]),
                  const SizedBox(height: 8),
                  Text(data['discoverable'] == true ? 'Discoverable profile' : 'Hidden from search',
                    textAlign: TextAlign.center),
                ],
              ),
            ))),
          ),
        )),
      );
    },
  );

  Future<bool> confirm(String title, String text) async =>
      await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(title),
          content: Text(text),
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

  Future<void> remove(SocialDoc doc) async {
    if (await confirm(
      'Remove connection?',
      'This removes the friendship or pending request. Existing SharedLore records remain.',
    )) {
      await act(() => _service.removeLink(doc.id));
    }
  }

  Future<void> createPlan(String friend, {String title = ''}) async {
    final draft = await showDialog<PlanDraft>(
      context: context,
      builder: (_) => _PlanDialog(initialTitle: title),
    );
    if (draft == null || !mounted) {
      return;
    }
    await act(
      () => _service.invite(
        other: friend,
        title: draft.title,
        location: draft.location,
        description: draft.description,
        date: draft.date,
      ),
      'SharedLore invitation sent!',
    );
    if (mounted) {
      setState(() => _showPlans = true);
    }
  }

  Widget relationship(SocialDoc doc) {
    final data = doc.data();
    final accepted = data['status'] == 'accepted';
    final incoming = data['receiver'] == _service.uid;
    return panel(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          person(other(data)),
          const SizedBox(height: 8),
          Text(
            accepted
                ? 'In your cast'
                : incoming
                ? 'Wants to join your cast'
                : 'Request sent',
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              if (!accepted && incoming)
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => act(
                          () => _service.acceptRequest(doc.id),
                          'Friend added!',
                        ),
                  child: const Text('Accept'),
                ),
              TextButton(
                onPressed: _busy ? null : () => remove(doc),
                child: Text(
                  accepted
                      ? 'Remove'
                      : incoming
                      ? 'Reject'
                      : 'Cancel request',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget cast(List<SocialDoc> links, bool visible) {
    final pending = links.where((d) => d.data()['status'] == 'pending').toList()
      ..sort(
        (a, b) => (b.data()['receiver'] == _service.uid ? 1 : 0).compareTo(
          a.data()['receiver'] == _service.uid ? 1 : 0,
        ),
      );
    final friends = links
        .where((d) => d.data()['status'] == 'accepted')
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        panel(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                visible
                    ? 'Your profile is discoverable'
                    : 'Your profile is private',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              const Text(
                'Discoverable lets people find you by username and see your thumbnail. People who already know your profile ID can still see your name, username and progress. Your memories stay private.',
              ),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: _busy
                    ? null
                    : () =>
                          act(visible ? _service.refreshDiscoverableProfile : _service.publishProfile, 'Public profile saved.'),
                child: Text(
                  visible ? 'Refresh public profile' : 'Make me discoverable',
                ),
              ),
              if (visible)
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => act(_service.hideProfile, 'Profile hidden.'),
                  child: const Text('Hide from search'),
                ),
            ],
          ),
        ),
        Text(
          'Find your people',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _search,
                enabled: !_busy,
                onSubmitted: (_) => search(),
                decoration: const InputDecoration(
                  hintText: 'Search @username',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
            ),
            IconButton(
              tooltip: 'Search',
              onPressed: _busy ? null : search,
              icon: const Icon(Icons.arrow_forward),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (_searched && _results.isEmpty)
          const Padding(
            padding: EdgeInsets.only(bottom: 16),
            child: Text('No profiles found.'),
          ),
        for (final result in _results)
          panel(
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${result.data()['name']}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text('@${result.data()['username']}'),
                const SizedBox(height: 8),
                ElevatedButton(
                  onPressed:
                      _busy ||
                          !visible ||
                          links.any((d) => d.id == _service.pairId(result.id))
                      ? null
                      : () => act(
                          () => _service.sendRequest(result.id),
                          'Friend request sent!',
                        ),
                  child: Text(
                    links.any((d) => d.id == _service.pairId(result.id))
                        ? 'Already connected / requested'
                        : visible
                        ? 'Add friend'
                        : 'Enable your public profile first',
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 14),
        Text(
          'Friend requests (${pending.where((d) => d.data()['receiver'] == _service.uid).length} incoming)',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 10),
        if (pending.isEmpty) const Text('No pending requests.'),
        ...pending.map(relationship),
        const SizedBox(height: 20),
        Text(
          'My Cast (${friends.length})',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 10),
        if (friends.isEmpty) const Text('Your cast is waiting to happen.'),
        ...friends.map(relationship),
      ],
    );
  }

  Widget sharedCard(SocialDoc doc) {
    final data = doc.data();
    final sender = data['sender'] == _service.uid;
    final pending = data['status'] == 'pending';
    final accepted = data['status'] == 'accepted';
    final bothDone = data['senderDone'] == true && data['receiverDone'] == true;
    final myDone = data[sender ? 'senderDone' : 'receiverDone'] == true;
    final stamp = data['scheduledAt'];
    final date = stamp is Timestamp ? stamp.toDate().toLocal() : null;
    final dateLabel = date == null
        ? 'Date unavailable'
        : '${date.day}/${date.month}/${date.year}  ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    return panel(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            data['title']?.toString() ?? 'SharedLore',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          person(other(data)),
          const SizedBox(height: 8),
          Text(dateLabel),
          if ((data['location'] ?? '').toString().isNotEmpty)
            Text('Where: ${data['location']}'),
          if ((data['description'] ?? '').toString().isNotEmpty)
            Text(data['description'].toString()),
          const SizedBox(height: 12),
          Text(
            bothDone
                ? 'Both confirmed!'
                : accepted
                ? 'Accepted · ${myDone ? "You confirmed" : "Awaiting your confirmation"}'
                : pending
                ? sender
                      ? 'Invitation sent'
                      : 'New invitation'
                : 'Cancelled',
          ),
          if (pending && !sender)
            ElevatedButton(
              onPressed: _busy
                  ? null
                  : () => act(
                      () => _service.acceptPlan(doc.id),
                      'Invitation accepted.',
                    ),
              child: const Text('Accept invitation'),
            ),
          if (accepted && !myDone)
            ElevatedButton(
              onPressed: _busy
                  ? null
                  : () async {
                      if (date == null || DateTime.now().isBefore(date)) {
                        message('Confirm after the scheduled activity begins.');
                        return;
                      }
                      if (await confirm(
                        'Activity done?',
                        'Confirm only after you have actually joined the activity.',
                      )) {
                        await act(() => _service.confirmPlan(doc.id, sender));
                      }
                    },
              child: const Text('I joined the activity'),
            ),
          if ((pending || accepted) && !bothDone)
            TextButton(
              onPressed: _busy
                  ? null
                  : () async {
                      if (await confirm(
                        'Cancel this plan?',
                        'Both people will see that the plan is cancelled.',
                      )) {
                        await act(() => _service.cancelPlan(doc.id));
                      }
                    },
              child: Text(pending && !sender ? 'Decline' : 'Cancel plan'),
            ),
          if (accepted && bothDone)
            StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              stream: _questStreams.putIfAbsent(
                doc.id,
                () => _service.watchSharedQuest(doc.id),
              ),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Text('Unable to load quest status.');
                }
                if (!snapshot.hasData) {
                  return const LinearProgressIndicator();
                }
                final quest = snapshot.data!.data();
                return ElevatedButton(
                  onPressed: _busy ? null : quest != null
                      ? () => openQuestDetails(context, 'shared_${doc.id}')
                      : () => act(
                          () => _service.addSharedQuest(doc.id),
                          'Quest added.',
                        ),
                  child: Text(
                    quest == null
                        ? 'Add to My Quest Gueh'
                        : quest['status'] == 'completed'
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

  Widget shared(List<SocialDoc> links) {
    final friends = links
        .where((d) => d.data()['status'] == 'accepted')
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // DAYLO_GROUP_LORE
        OutlinedButton.icon(
          onPressed: _busy
              ? null
              : () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const GroupLoreScreen()),
                ),
          icon: const Icon(Icons.group_outlined),
          label: const Text('Group SharedLore (3-4 people)'),
        ),
        const SizedBox(height: 16),
        Text(
          'Plan something together',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 12),
        if (friends.isEmpty) const Text('Add a friend in The Cast first.'),
        for (final friend in friends)
          panel(
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                person(other(friend.data())),
                TextButton.icon(
                  onPressed: _busy
                      ? null
                      : () => createPlan(other(friend.data())),
                  icon: const Icon(Icons.add),
                  label: const Text('New SharedLore'),
                ),
              ],
            ),
          ),
        const SizedBox(height: 20),
        Text('Your plans', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 12),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _plans,
          builder: (context, snap) {
            if (snap.hasError) {
              return const Text(
                'Unable to load SharedLore. Check Firebase Rules.',
              );
            }
            if (!snap.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final docs = snap.data!.docs.toList()
              ..sort((a, b) {
                final x = a.data()['scheduledAt'];
                final y = b.data()['scheduledAt'];
                return x is Timestamp && y is Timestamp ? y.compareTo(x) : 0;
              });
            if (docs.isEmpty) {
              return const Text('No plans yet.');
            }
            return Column(children: docs.map(sharedCard).toList());
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.viewPlanId != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('SharedLore details')),
        body: SafeArea(child: Center(child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _plans,
            builder: (context, snapshot) {
              if (snapshot.hasError) return const Center(child: Text('Could not load plan.'));
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
              final matches = snapshot.data!.docs.where((doc) => doc.id == widget.viewPlanId);
              if (matches.isEmpty) return const Center(child: Text('Plan unavailable.'));
              return ListView(padding: const EdgeInsets.all(20), children: [
                if (_busy) const LinearProgressIndicator(),
                sharedCard(matches.first),
              ]);
            },
          ),
        ))),
      );
    }
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Daylo.')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'GOOD STORIES ARE BETTER TOGETHER',
                    style: GoogleFonts.spaceMono(
                      fontSize: 11,
                      color: colors.primary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _showPlans ? 'SharedLore.' : 'The Cast.',
                    style: Theme.of(context).textTheme.headlineLarge,
                  ),
                  const SizedBox(height: 8),
                  if (_busy) const LinearProgressIndicator(),
                  const SizedBox(height: 20),
                  StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                    stream: _me,
                    builder: (context, me) {
                      if (me.hasError) {
                        return const Text(
                          'Unable to load profile. Publish the new Firebase Rules.',
                        );
                      }
                      if (!me.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                        stream: _friends,
                        builder: (context, links) {
                          if (links.hasError) {
                            return const Text(
                              'Unable to load friends. Check Firebase Rules.',
                            );
                          }
                          if (!links.hasData) {
                            return const Center(
                              child: CircularProgressIndicator(),
                            );
                          }
                          return _showPlans
                              ? shared(links.data!.docs)
                              : cast(links.data!.docs, me.data!.exists);
                        },
                      );
                    },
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

class PlanDraft {
  const PlanDraft(this.title, this.location, this.description, this.date);
  final String title, location, description;
  final DateTime date;
}

class _PlanDialog extends StatefulWidget {
  const _PlanDialog({this.initialTitle = ''});
  final String initialTitle;
  @override
  State<_PlanDialog> createState() => _PlanDialogState();
}

class _PlanDialogState extends State<_PlanDialog> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.initialTitle);
  final _location = TextEditingController(),
      _description = TextEditingController();
  DateTime? _date;
  String? _error;
  @override
  void dispose() {
    _title.dispose();
    _location.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> pickDate() async {
    final now = DateTime.now();
    final chosen = await showDatePicker(
      context: context,
      initialDate: _date ?? now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 2),
    );
    if (chosen == null || !mounted) {
      return;
    }
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(
        _date ?? now.add(const Duration(minutes: 5)),
      ),
    );
    if (time == null || !mounted) {
      return;
    }
    setState(() {
      _date = DateTime(
        chosen.year,
        chosen.month,
        chosen.day,
        time.hour,
        time.minute,
      );
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('New SharedLore'),
    content: SingleChildScrollView(
      child: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _title,
              maxLength: 80,
              decoration: const InputDecoration(labelText: 'Activity *'),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _location,
              maxLength: 100,
              decoration: const InputDecoration(labelText: 'Place (optional)'),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _description,
              maxLength: 300,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Plan details (optional)',
              ),
            ),
            TextButton.icon(
              onPressed: pickDate,
              icon: const Icon(Icons.calendar_today_outlined),
              label: Text(
                _date == null
                    ? 'Choose date and time *'
                    : '${_date!.day}/${_date!.month}/${_date!.year} ${TimeOfDay.fromDateTime(_date!).format(context)}',
              ),
            ),
            if (_error != null)
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      TextButton(
        onPressed: () {
          if (!_form.currentState!.validate()) {
            return;
          }
          if (_date == null || !_date!.isAfter(DateTime.now())) {
            setState(() => _error = 'Choose a future date and time.');
            return;
          }
          Navigator.pop(
            context,
            PlanDraft(
              _title.text.trim(),
              _location.text.trim(),
              _description.text.trim(),
              _date!,
            ),
          );
        },
        child: const Text('Send invitation'),
      ),
    ],
  );
}

