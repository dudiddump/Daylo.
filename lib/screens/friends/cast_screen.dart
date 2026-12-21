import 'dart:async';
import '../../services/geoapify_places_service.dart';
import '../../services/shared_lore_state.dart';
import '../shared/shared_plan_fields.dart';
import '../quests/quest_detail_screen.dart';

import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';

import '../../providers/theme_provider.dart';
import '../../services/social_service.dart';
import '../../services/gamification_service.dart';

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
  bool _showAllDuoFriends = false;
  Timer? _scheduleTimer;
  late bool _showPlans = widget.showPlans;

  @override
  void initState() {
    super.initState();
    _scheduleTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted && _showPlans) setState(() {});
    });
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
    _scheduleTimer?.cancel();
    _search.dispose();
    super.dispose();
  }

  void message(String text) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    }
  }

  Future<bool> act(Future<void> Function() action, [String? success]) async {
    if (_busy) {
      return false;
    }
    setState(() => _busy = true);
    try {
      await action().timeout(const Duration(seconds: 20));
      if (success != null) {
        message(success);
      }
      return true;
    } on TimeoutException {
      message('Connection is slow. Check the plan status before retrying.');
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
    return false;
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

  Widget panel(Widget child, {double padding = 16}) {
    final colors = Theme.of(context).colorScheme;
    final cherry =
        context.watch<ThemeProvider>().currentTheme == DayloTheme.cherryCrush;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: EdgeInsets.all(padding),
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
  MemoryImage? _photo(Map<String, dynamic>? data) {
    final encoded = data?['avatarBase64'];
    if (encoded is String && encoded.isNotEmpty && encoded.length <= 60000) {
      try { return MemoryImage(base64Decode(encoded)); } catch (_) {}
    }
    return null;
  }

  Widget _avatar(Map<String, dynamic>? data, {double radius = 18}) {
    final photo = _photo(data);
    final name = (data?['name'] ?? data?['username'] ?? '').toString();
    return CircleAvatar(radius: radius, backgroundImage: photo,
      child: photo == null ? Text(name.isEmpty ? '?' : name.substring(0, 1).toUpperCase()) : null);
  }

  void _openPerson(String id) {
    final stream = _service.watchPerson(id);
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => Scaffold(
        appBar: AppBar(title: const Text('The Cast')),
        body: SafeArea(child: StreamBuilder<Map<String, dynamic>?>(
          stream: stream,
          builder: (context, snapshot) {
            final data = snapshot.data;
            if (data == null) {
              return Center(child: Text(snapshot.hasError ? 'Profil gagal di-load. Cek koneksi atau Rules.'
                : snapshot.connectionState == ConnectionState.waiting ? 'Lagi load profil…'
                : 'Profil belum ke-sync. Minta temanmu buka DAYLO.'));
            }
            final name = (data['name'] ?? data['username'] ?? 'Cast member').toString();
            return ListView(padding: const EdgeInsets.all(20), children: [
              Center(child: _avatar(data, radius: 48)),
              const SizedBox(height: 16),
              Text(name, textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineMedium),
              Text('@${data['username'] ?? ''}', textAlign: TextAlign.center),
              const SizedBox(height: 24),
              Row(children: [
                _friendStat(context, Icons.auto_awesome, 'Level', data['level']),
                const SizedBox(width: 8),
                _friendStat(context, Icons.emoji_events_outlined, 'Canon Events', data['canonCount']),
              ]),
              const SizedBox(height: 8),
              Row(children: [
                _friendStat(context, Icons.stars_outlined, 'LorePoints', data['points']),
                const SizedBox(width: 8),
                _friendStat(context, Icons.local_fire_department_outlined, 'Day Streak',
                  GameStats.visibleStreak(data, DateTime.now())),
              ]),
              if (data['level'] == null || data['canonCount'] == null ||
                  data['points'] == null || data['streak'] == null)
                const Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: Text('Stats belum ke-sync. Minta temanmu buka DAYLO versi terbaru atau tap Sync my Cast identity.',
                    textAlign: TextAlign.center),
                ),
              const SizedBox(height: 8),
              Text(data['discoverable'] == true ? 'Profil discoverable' : 'Hidden dari search',
                textAlign: TextAlign.center),
            ]);
          },
        )),
      ),
    ));
  }

  Widget _friendStat(BuildContext context, IconData icon, String label, Object? value) {
    final theme = Theme.of(context);
    return Expanded(child: Card(
      child: Padding(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
        child: Column(children: [
          Icon(icon, color: icon == Icons.local_fire_department_outlined && theme.brightness == Brightness.dark
              ? theme.colorScheme.secondary : theme.colorScheme.primary, size: 22),
          const SizedBox(height: 6),
          FittedBox(fit: BoxFit.scaleDown, child: Text(value?.toString() ?? '–', style: theme.textTheme.headlineMedium)),
          Text(label, textAlign: TextAlign.center, style: theme.textTheme.bodySmall),
        ]),
      ),
    ));
  }

  Widget person(String id, {bool create = false}) => StreamBuilder<Map<String, dynamic>?>(
    stream: _profiles.putIfAbsent(id, () => _service.watchPerson(id)),
    builder: (context, snap) {
      final data = snap.data;
      final name = (data?['name'] ?? data?['username'] ??
        (snap.connectionState == ConnectionState.waiting ? 'Lagi load profil…' : 'Profil belum tersedia')).toString();
      return ListTile(
        dense: true,
        visualDensity: VisualDensity.compact,
        contentPadding: EdgeInsets.zero,
        leading: InkWell(
          customBorder: const CircleBorder(),
          onTap: () => _openPerson(id),
          child: _avatar(data),
        ),
        title: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: data?['username'] != null ? Text('@${data!['username']}') :
          (snap.hasError ? const Text('Check connection or Rules') : null),
        trailing: create ? IconButton(
          tooltip: 'Bikin SharedLore',
          onPressed: _busy ? null : () => createPlan(id),
          icon: const Icon(Icons.add_circle_outline),
        ) : const Icon(Icons.chevron_right, size: 18),
        onTap: create ? null : () => _openPerson(id),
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
        end: draft.end,
        place: draft.place,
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
                      ? 'Hapus'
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
                    ? 'Profil kamu discoverable'
                    : 'Profil kamu private',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              const Text(
                'Saat discoverable, orang bisa cari username dan lihat foto profil kamu. Orang yang sudah tahu ID profil tetap bisa lihat nama dan stats kamu. Memories tetap private.',
              ),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: _busy
                    ? null
                    : () =>
                          act(() async {
                            await _service.syncOwnIdentity();
                            if (visible) {
                              await _service.refreshDiscoverableProfile();
                            } else {
                              await _service.publishProfile();
                            }
                          }, 'Profil tersimpan.'),
                child: Text(
                  visible ? 'Refresh profil' : 'Bikin discoverable',
                ),
              ),
              TextButton(onPressed: _busy ? null : () => act(_service.syncOwnIdentity, 'Profil dan stats udah ke-sync.'),
                child: const Text('Sync my Cast identity')),
              if (visible)
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => act(_service.hideProfile, 'Profil disembunyikan.'),
                  child: const Text('Hide dari search'),
                ),
            ],
          ),
        ),
        Text(
          'Cari teman',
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
                  hintText: 'Cari @username',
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
            child: Text('Profil ga ketemu.'),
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
        if (pending.isEmpty) const Text('Ga ada request baru.'),
        ...pending.map(relationship),
        const SizedBox(height: 20),
        Text(
          'My Cast (${friends.length})',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 10),
        if (friends.isEmpty) const Text('Belum ada teman di Cast kamu.'),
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
    final end = sharedLoreEnd(data)?.toLocal();
    final dateLabel = date == null ? 'Date unavailable'
        : sharedScheduleLabel(context, date, data['endsAt'] == null ? null : end);
    final ended = sharedLoreEnded(data, DateTime.now());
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
                ? 'Completed · ready to make it Canon'
                : accepted
                ? (myDone ? 'Waiting for your friend to confirm' : !ended ? 'Upcoming' : data['senderDone'] == true || data['receiverDone'] == true ? 'Confirm your attendance' : 'Ready to complete')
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
              child: const Text('Accept invite'),
            ),
          if (accepted && !myDone)
            ElevatedButton(
              onPressed: _busy
                  ? null
                  : () async {
                      if (!sharedLoreEnded(data, DateTime.now())) {
                        message('Confirm after the scheduled end time.');
                        return;
                      }
                      if (await confirm(
                        'Confirm attendance?',
                        'Did you and your friend both attend? Your friend must confirm too.',
                      )) {
                        await act(() => _service.confirmPlan(doc.id, sender), 'Attendance confirmed.');
                      }
                    },
              child: Text(data['senderDone'] == true || data['receiverDone'] == true
                ? 'Confirm attendance' : 'Set complete'),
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
              child: Text(pending && !sender ? 'Tolak' : 'Batalin plan'),
            ),
          if (accepted && bothDone)
            StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              stream: _questStreams.putIfAbsent(
                doc.id,
                () => _service.watchSharedQuest(doc.id),
              ),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Text('Gagal load status quest.');
                }
                if (!snapshot.hasData) {
                  return const LinearProgressIndicator();
                }
                final quest = snapshot.data!.data();
                return ElevatedButton(
                  onPressed: _busy ? null : () async {
                    if (quest?['status'] == 'completed') {
                      await openQuestDetails(context, 'shared_${doc.id}');
                      return;
                    }
                    if (quest == null && !await act(() => _service.addSharedQuest(doc.id))) return;
                    if (mounted && context.mounted) {
                      await openSharedCanon(context, 'shared_${doc.id}');
                    }
                  },
                  child: Text(
                    quest == null
                        ? 'Make it Canon'
                        : quest['status'] == 'completed'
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

  Widget shared(List<SocialDoc> links) {
    final friends = links
        .where((d) => d.data()['status'] == 'accepted')
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(children: [
          Expanded(child: Text('My Cast', style: Theme.of(context).textTheme.titleLarge)),
          if (friends.length > 3)
            TextButton(onPressed: () => setState(() => _showAllDuoFriends = !_showAllDuoFriends),
              child: Text(_showAllDuoFriends ? 'Ringkas' : 'Lihat semua')),
        ]),
        if (friends.isEmpty) const Text('Add teman di The Cast dulu.'),
        if (friends.isNotEmpty)
          panel(ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 176),
            child: ListView.separated(
              primary: false,
              shrinkWrap: true,
              itemCount: _showAllDuoFriends ? friends.length : friends.take(3).length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, index) => person(other(friends[index].data()), create: true),
            ),
          ), padding: 8),
        const SizedBox(height: 12),
        Text('Plan kamu', style: Theme.of(context).textTheme.headlineSmall),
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
              return const Text('Belum ada plan.');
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
        appBar: AppBar(title: const Text('Detail SharedLore')),
        body: SafeArea(child: Center(child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _plans,
            builder: (context, snapshot) {
              if (snapshot.hasError) return const Center(child: Text('Plan gagal di-load.'));
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
              final matches = snapshot.data!.docs.where((doc) => doc.id == widget.viewPlanId);
              if (matches.isEmpty) return const Center(child: Text('Plan ga tersedia.'));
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
                    _showPlans ? 'Duo SharedLore.' : 'The Cast.',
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
  const PlanDraft(this.title, this.location, this.description, this.date, this.end, this.place);
  final String title, location, description;
  final DateTime date, end;
  final DayloPlace? place;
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
  DateTime? _date, _end;
  DayloPlace? _selectedPlace;
  String? _error;
  @override
  void dispose() {
    _title.dispose();
    _location.dispose();
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Bikin SharedLore'),
    content: SingleChildScrollView(
      child: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _title,
              maxLength: 80,
              decoration: const InputDecoration(labelText: 'Aktivitas *'),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Wajib diisi' : null,
            ),
            const SizedBox(height: 8),
            SharedPlanPlaceField(controller: _location, selected: _selectedPlace,
              onSelected: (place) => setState(() => _selectedPlace = place)),
            const SizedBox(height: 8),
            TextFormField(
              controller: _description,
              maxLength: 300,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Detail plan (opsional)',
              ),
            ),
            const SizedBox(height: 8),
            SharedScheduleFields(start: _date, end: _end,
              onChanged: (start, end) => setState(() {
                _date = start;
                _end = end;
                _error = null;
              })),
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
        child: const Text('Batal'),
      ),
      TextButton(
        onPressed: () {
          if (!_form.currentState!.validate()) {
            return;
          }
          if (_date == null || _end == null || !_date!.isAfter(DateTime.now()) || !_end!.isAfter(_date!)) {
            setState(() => _error = 'Pilih jadwal yang belum lewat.');
            return;
          }
          Navigator.pop(
            context,
            PlanDraft(
              _title.text.trim(),
              _location.text.trim(),
              _description.text.trim(),
              _date!,
              _end!,
              _selectedPlace,
            ),
          );
        },
        child: const Text('Kirim invite'),
      ),
    ],
  );
}

