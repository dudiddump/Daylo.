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

  List<List<Map<String, dynamic>>> _groups(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final groups = <String, List<Map<String, dynamic>>>{};
    for (final doc in docs) {
      final data = doc.data();
      final location = data['location']?.toString().trim() ?? '';
      if (location.isEmpty) continue;
      final id = data['placeId']?.toString().trim() ?? '';
      final key = id.isEmpty ? 'name:${_normal(location)}' : 'id:$id';
      (groups[key] ??= []).add(data);
    }
    return groups.values.toList();
  }

  Widget _placeRow(List<Map<String, dynamic>> group) {
    final label = group.first['location'].toString();
    final query = (group.first['placeMapsQuery'] ?? label).toString();
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.place_outlined),
      title: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text('${group.length} ${group.length == 1 ? 'visit' : 'visits'}'),
      onTap: () => _maps(query),
      trailing: IconButton(
        tooltip: 'Directions',
        onPressed: () => _maps(query, directions: true),
        icon: const Icon(Icons.directions_outlined),
      ),
    );
  }

  Widget _recent(List<List<Map<String, dynamic>>> groups) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(children: [
        Expanded(child: Text('Recently visited',
          style: Theme.of(context).textTheme.titleLarge)),
        if (groups.length > 3)
          TextButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => Scaffold(
                appBar: AppBar(title: const Text('DAYLO visited places')),
                body: SafeArea(child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: groups.map(_placeRow).toList(),
                )),
              ),
            )),
            child: const Text('See all'),
          ),
      ]),
      if (groups.isEmpty)
        const Text('Add a location when you Make it Canon.')
      else
        _panel(Column(children: groups.take(3).map(_placeRow).toList())),
    ],
  );

  Widget _manage(AsyncSnapshot<Map<String, int>?> timeline) => _panel(
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Google Maps Timeline', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(timeline.hasError
          ? 'Could not read saved summary.'
          : timeline.data == null
              ? 'Import Timeline JSON (up to 25 MB).'
              : 'Imported · saved on this device.',
          style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _busy ? null : _import,
          icon: const Icon(Icons.file_upload_outlined),
          label: const Text('Import Timeline JSON'),
        ),
        if (timeline.data != null)
          TextButton(onPressed: _busy ? null : _clear,
            child: const Text('Clear imported summary')),
        if (_busy) const LinearProgressIndicator(),
        Text('No location tracking or LorePoints from imports.',
          style: Theme.of(context).textTheme.bodySmall),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('The Footprint')),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _events,
            builder: (context, events) => FutureBuilder<Map<String, int>?>(
              future: _timeline,
              builder: (context, timeline) {
                final groups = _groups(events.data?.docs ??
                  <QueryDocumentSnapshot<Map<String, dynamic>>>[]);
                final visits = groups.fold<int>(0, (n, g) => n + g.length);
                final imported = timeline.connectionState == ConnectionState.done &&
                  !timeline.hasError ? timeline.data : null;
                final ready = events.hasData && !events.hasError;
                return ListView(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(20),
                  children: [
                    Text(imported != null ? 'Google Maps history' : 'DAYLO visits',
                      style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    if (imported != null || ready)
                      Row(children: [
                        _stat('Places visited', imported?['places'] ?? groups.length,
                          Icons.place_outlined),
                        const SizedBox(width: 10),
                        _stat('Total visits', imported?['visits'] ?? visits,
                          Icons.explore_outlined),
                      ])
                    else if (events.hasError)
                      const Text('Could not load your visits.')
                    else
                      const LinearProgressIndicator(),
                    if (imported != null && ready) ...[
                      const SizedBox(height: 8),
                      Text('DAYLO · ${groups.length} places · $visits visits',
                        style: Theme.of(context).textTheme.titleSmall),
                      Text('Separate sources, to avoid duplicate visits.',
                        style: Theme.of(context).textTheme.bodySmall),
                    ],
                    if ((imported?['unidentified'] ?? 0) > 0)
                      Text('${imported!['unidentified']} imported visits without a place ID',
                        style: Theme.of(context).textTheme.bodySmall),
                    const SizedBox(height: 16),
                    _manage(timeline),
                    const SizedBox(height: 20),
                    if (ready) _recent(groups),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    ),
  );
}
