import 'package:material_ui/material_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../services/timeline_import_service.dart';

class FootprintScreen extends StatefulWidget {
  const FootprintScreen({super.key});
  @override
  State<FootprintScreen> createState() => _FootprintScreenState();
}

class _FootprintScreenState extends State<FootprintScreen> {
  final _uid = FirebaseAuth.instance.currentUser!.uid;
  late final _events = FirebaseFirestore.instance
      .collection('users')
      .doc(_uid)
      .collection('canonEvents')
      .orderBy('completedAt', descending: true)
      .snapshots();
  late Future<Map<String, int>?> _timeline = TimelineImportService.read(_uid);
  final _scrollController = ScrollController();
  bool _busy = false;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _message(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _maps(String place, {bool directions = false}) async {
    final url = Uri.https(
      'www.google.com',
      directions ? '/maps/dir/' : '/maps/search/',
      {'api': '1', if (directions) 'destination': place else 'query': place},
    );
    try {
      if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
        _message('Could not open Google Maps.');
      }
    } catch (_) {
      _message('Could not open Google Maps.');
    }
  }

  Future<void> _import() async {
    if (_busy) {
      return;
    }
    setState(() => _busy = true);
    var saving = false;
    try {
      final result = await TimelineImportService.pick();
      if (result == null ||
          !mounted ||
          FirebaseAuth.instance.currentUser?.uid != _uid) {
        return;
      }
      final yes = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Replace imported summary?'),
          content: Text(
            '${result['visits']} visit records, ${result['places']} unique place IDs. Only these counts will be stored locally. No raw locations or file will be uploaded.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Import'),
            ),
          ],
        ),
      );
      if (yes != true ||
          !mounted ||
          FirebaseAuth.instance.currentUser?.uid != _uid) {
        return;
      }
      saving = true;
      await TimelineImportService.save(_uid, result);
      if (mounted) {
        setState(() => _timeline = Future.value(result));
        if (_scrollController.hasClients) {
          _scrollController.jumpTo(0);
        }
        _message('Timeline imported. Your Footprint is updated.');
      }
    } on FormatException catch (e) {
      _message(e.message);
    } catch (e) {
      debugPrint('Timeline ${saving ? "save" : "read"} failed: ${e.runtimeType}');
      _message(saving
          ? 'JSON read successfully, but local storage failed. Try again or check your browser storage settings.'
          : 'Could not open the selected JSON. Check the file and try again.');
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _clear() async {
    setState(() => _busy = true);
    try {
      await TimelineImportService.clear(_uid);
      if (mounted) {
        setState(() => _timeline = TimelineImportService.read(_uid));
      }
    } catch (_) {
      _message('Could not remove imported summary.');
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Widget _panel(Widget child) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colors.primary.withValues(alpha: 0.65),
          width: 1.4,
        ),
      ),
      child: child,
    );
  }

  Widget _stat(String label, int count, IconData icon) => Expanded(
    child: _panel(
      Column(
        children: [
          Icon(icon, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 8),
          Text('$count', style: Theme.of(context).textTheme.headlineMedium),
          Text(label, textAlign: TextAlign.center),
        ],
      ),
    ),
  );
  String _normal(String text) =>
      text.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();

  Widget _importedVisits() => FutureBuilder<Map<String, int>?>(
    future: _timeline,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const Padding(
          padding: EdgeInsets.only(bottom: 16),
          child: LinearProgressIndicator(),
        );
      }
      final data = snapshot.data;
      if (snapshot.hasError || data == null) {
        return const SizedBox.shrink();
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Google Maps Timeline',
            style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 10),
          Row(
            children: [
              _stat('Places visited', data['places']!, Icons.place_outlined),
              const SizedBox(width: 10),
              _stat('Total visits', data['visits']!, Icons.explore_outlined),
            ],
          ),
          const SizedBox(height: 8),
          Text('Imported history · Saved on this device',
            style: Theme.of(context).textTheme.bodySmall),
          if ((data['unidentified'] ?? 0) > 0)
            Text('${data['unidentified']} visits without a place ID',
              style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 24),
        ],
      );
    },
  );

  Widget _visits(List<QueryDocumentSnapshot<Map<String, dynamic>>> docs) {
    final groups = <String, List<Map<String, dynamic>>>{};
    var missing = 0;
    for (final doc in docs) {
      final data = doc.data();
      final location = (data['location'] ?? '').toString().trim();
      if (location.isEmpty) {
        missing++;
        continue;
      }
      final id = data['placeId']?.toString().trim() ?? '';
      final key = id.isEmpty ? 'name:${_normal(location)}' : 'id:$id';
      (groups[key] ??= []).add(data);
    }
    final total = docs.length - missing;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('DAYLO visits', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 10),
        Row(
          children: [
            _stat('Places visited', groups.length, Icons.place_outlined),
            const SizedBox(width: 10),
            _stat('Total visits', total, Icons.explore_outlined),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          'Visits from your LoreCards. These are kept separate from Google Maps to avoid counting the same visit twice. $missing memories have no location.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 20),
        Text(
          'Recently visited on DAYLO',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 10),
        if (groups.isEmpty)
          _panel(
            const Text(
              'No places yet. Add a place name when you Make it Canon or edit a LoreCard.',
            ),
          ),
        for (final group in groups.values)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _panel(
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    (group.first['location'] ?? '').toString(),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Text(
                    '${group.length} ${group.length == 1 ? 'visit' : 'visits'}',
                  ),
                  Wrap(
                    spacing: 10,
                    children: [
                      TextButton.icon(
                        onPressed: () =>
                            _maps((group.first['placeMapsQuery'] ?? group.first['location']).toString()),
                        icon: const Icon(Icons.map_outlined),
                        label: const Text('Open Maps'),
                      ),
                      TextButton.icon(
                        onPressed: () => _maps(
                          (group.first['placeMapsQuery'] ?? group.first['location']).toString(),
                          directions: true,
                        ),
                        icon: const Icon(Icons.directions_outlined),
                        label: const Text('Directions'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('The Footprint')),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: ListView(
            controller: _scrollController,
            padding: const EdgeInsets.all(24),
            children: [
              Text(
                'The Footprint.',
                style: Theme.of(context).textTheme.headlineLarge,
              ),
              const SizedBox(height: 8),
              const Text('Every little adventure leaves a mark.'),
              const SizedBox(height: 24),
              _importedVisits(),
              StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _events,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return _panel(const Text('Could not load your visits.'));
                  }
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  return _visits(snapshot.data!.docs);
                },
              ),
              const SizedBox(height: 24),
              Text(
                'Manage Timeline import',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              _panel(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Import a semantic Timeline JSON export (up to 25 MB). Only the summary is saved on this device. No LorePoints or automatic location tracking.',
                    ),
                    const SizedBox(height: 10),
                    FutureBuilder<Map<String, int>?>(
                      future: _timeline,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState != ConnectionState.done) {
                          return const LinearProgressIndicator();
                        }
                        if (snapshot.hasError) {
                          return const Text('Could not read saved summary.');
                        }
                        final data = snapshot.data;
                        if (data == null) {
                          return const Text('No imported summary.');
                        }
                        return const Text('Timeline imported. Your stats are shown above.');
                      },
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: _busy ? null : _import,
                      icon: const Icon(Icons.file_upload_outlined),
                      label: const Text('Import Timeline JSON'),
                    ),
                    TextButton(
                      onPressed: _busy ? null : _clear,
                      child: const Text('Clear imported summary'),
                    ),
                    if (_busy) const LinearProgressIndicator(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

