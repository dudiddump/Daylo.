import '../../services/geoapify_places_service.dart';
import '../shared/location_picker.dart';
import '../shared/replace_canon_photo_button.dart';
import '../recap/day_recap_screen.dart';

import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';

import '../../providers/theme_provider.dart';
import '../../services/canon_service.dart';
import '../../services/vault_service.dart';

const _categories = <String, String>{
  'nature': 'Nature & Outdoor',
  'food': 'Food & Culinary',
  'art': 'Art & Culture',
  'sports': 'Sports & Fitness',
  'wellness': 'Wellness & Relaxation',
  'creative': 'Creative & Hobby',
  'entertainment': 'Entertainment',
  'shopping': 'Shopping & Lifestyle',
  'travel': 'Travel & Exploration',
  'learning': 'Learning & Growth',
  'social': 'Social & Community',
  'photography': 'Photography',
  'personal': 'Personal',
};

String _value(Map<String, dynamic> data, String key, [String fallback = '']) =>
    data[key]?.toString() ?? fallback;

String _dateLabel(dynamic value) {
  if (value is! Timestamp) return 'Date unavailable';
  final date = value.toDate().toLocal();
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}

String _sourceLabel(String value) {
  switch (value) {
    case 'miniDrop':
      return 'MiniDrop';
    case 'dayDrop':
      return 'DayDrop';
    case 'outside':
      return 'The Outside';
    case 'sharedLore':
      return 'SharedLore';
    default:
      return 'My Quest Gueh';
  }
}

Border _outline(BuildContext context) {
  final colors = Theme.of(context).colorScheme;
  final cherry =
      context.read<ThemeProvider>().currentTheme == DayloTheme.cherryCrush;
  return Border.all(
    color: cherry
        ? const Color(0xFFD84A73)
        : colors.onSurface.withValues(alpha: 0.12),
    width: cherry ? 1.4 : 1,
  );
}

class LoreVaultScreen extends StatefulWidget {
  const LoreVaultScreen({super.key});

  @override
  State<LoreVaultScreen> createState() => _LoreVaultScreenState();
}

class _LoreVaultScreenState extends State<LoreVaultScreen> {
  final CanonService _canon = CanonService();
  final _search = TextEditingController();
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _stream;
  String _filter = 'all';

  @override
  void initState() {
    super.initState();
    _stream = _canon.watchCanonEvents();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Widget _empty(String title, String message, IconData icon) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(26),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: _outline(context),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Icon(icon, size: 48, color: theme.colorScheme.primary),
          const SizedBox(height: 16),
          Text(
            title,
            style: theme.textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(message, textAlign: TextAlign.center),
        ],
      ),
    );
  }

  Widget _card(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final category = _value(data, 'category', 'personal');
    final location = _value(data, 'location');
    final mood = VaultService.moods[_value(data, 'mood')];
    return InkWell(
      key: ValueKey(doc.id),
      borderRadius: BorderRadius.circular(16),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => LoreCardScreen(canonId: doc.id)),
      ),
      child: Container(
        decoration: BoxDecoration(
          color: colors.surface,
          border: _outline(context),
          borderRadius: BorderRadius.circular(16),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: 1.2,
              child: CanonPhoto(photoId: _value(data, 'photoId'), compact: true),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _dateLabel(data['completedAt']),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.spaceMono(
                      fontSize: 10,
                      color: colors.primary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _value(data, 'title', 'Untitled memory'),
                    style: theme.textTheme.titleMedium,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 5),
                  Text(
                    _categories[category] ?? category,
                    style: theme.textTheme.bodySmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (location.isNotEmpty) ...[
                    const SizedBox(height: 5),
                    Text(
                      location,
                      style: theme.textTheme.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  if (mood != null) ...[
                    const SizedBox(height: 5),
                    Text(
                      mood,
                      style: theme.textTheme.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _stream,
      builder: (context, snapshot) {
        final all =
            snapshot.data?.docs ??
            <QueryDocumentSnapshot<Map<String, dynamic>>>[];
        final query = _search.text.trim().toLowerCase();
        final filtered = all.where((doc) {
          final data = doc.data();
          final category = _value(data, 'category', 'personal');
          final text =
              '${_value(data, 'title')} ${_value(data, 'story')} '
                      '${_value(data, 'location')} ${_categories[category] ?? category}'
                  .toLowerCase();
          return (_filter == 'all' || category == _filter) &&
              text.contains(query);
        }).toList();
        return ListView(
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 30),
          children: [
            Text(
              'THE LITTLE THINGS THAT MATTER',
              style: GoogleFonts.spaceMono(
                fontSize: 11,
                letterSpacing: 1,
                color: colors.primary,
              ),
            ),
            const SizedBox(height: 10),
            Text('LoreVault.', style: theme.textTheme.headlineLarge),
            const SizedBox(height: 8),
            Text(
              'Kumpulan momen dari offline era kamu.',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: colors.primary,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Icon(Icons.auto_awesome, color: colors.onPrimary, size: 26),
                  const SizedBox(width: 12),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        snapshot.hasData ? '${all.length}' : '–',
                        style: GoogleFonts.sora(
                          fontSize: 84,
                          height: 1,
                          letterSpacing: -5,
                          fontWeight: FontWeight.w800,
                          color: colors.onPrimary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Text(
                      'Memories in your vault',
                      style: GoogleFonts.sora(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: colors.onPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const DayRecapScreen())),
              icon: const Icon(Icons.calendar_today_outlined),
              label: const Text('Day Recap'),
            ),
            const SizedBox(height: 6),
            OutlinedButton.icon(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const DayRecapScreen(weekly: true))),
              icon: const Icon(Icons.calendar_view_week_outlined),
              label: const Text('Weekly Recap'),
            ),
            const SizedBox(height: 20),
            Text('LoreCards', style: theme.textTheme.headlineSmall),
            const SizedBox(height: 14),
            TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Cari memory...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () => setState(_search.clear),
                        icon: const Icon(Icons.close),
                      ),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: colors.surface,
                border: _outline(context),
                borderRadius: BorderRadius.circular(14),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _filter,
                  isExpanded: true,
                  items: {'all': 'All vibes', ..._categories}.entries
                      .map(
                        (e) => DropdownMenuItem(
                          value: e.key,
                          child: Text(e.value),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) setState(() => _filter = value);
                  },
                ),
              ),
            ),
            const SizedBox(height: 18),
            if (snapshot.hasError)
              _empty(
                'Unable to load memories',
                'Check your connection and Firestore Rules.',
                Icons.error_outline,
              )
            else if (!snapshot.hasData)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (all.isEmpty)
              _empty(
                'Your vault is waiting.',
                'Complete a quest with Make it Canon to unlock your first LoreCard.',
                Icons.photo_library_outlined,
              )
            else if (filtered.isEmpty)
              _empty(
                'No memories found.',
                'Try another search or vibe.',
                Icons.search_off,
              )
            else ...[
              Text(
                '${filtered.length} ${filtered.length == 1 ? 'memory' : 'memories'}',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              LayoutBuilder(
                builder: (context, constraints) {
                  final twoColumns = constraints.maxWidth >= 320;
                  final width = twoColumns
                      ? (constraints.maxWidth - 12) / 2
                      : constraints.maxWidth;
                  return Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      for (final doc in filtered)
                        SizedBox(width: width, child: _card(doc)),
                    ],
                  );
                },
              ),
            ],
          ],
        );
      },
    );
  }
}

// Private cloud photo loader with an offline cache. Its Future is cached across rebuilds.
/// Resolves the current Canon Event for a quest, including older events
/// whose document ID differs from the quest ID. Never reads another user's photos.
class QuestCanonPreview extends StatefulWidget {
  const QuestCanonPreview({super.key, required this.questId,
    this.canonId, this.showOpen = false});
  final String questId;
  final String? canonId;
  final bool showOpen;

  @override
  State<QuestCanonPreview> createState() => _QuestCanonPreviewState();
}

class _QuestCanonPreviewState extends State<QuestCanonPreview> {
  late Stream<DocumentSnapshot<Map<String, dynamic>>> _direct;
  late Stream<QuerySnapshot<Map<String, dynamic>>> _legacy;
  void _setup() {
    final service = CanonService();
    final id = widget.canonId?.trim();
    _direct = service.watchCanonEvent(id == null || id.isEmpty ? widget.questId : id);
    _legacy = service.canonRef.where('questId', isEqualTo: widget.questId).limit(1).snapshots();
  }

  @override
  void initState() {
    super.initState();
    _setup();
  }

  @override
  void didUpdateWidget(covariant QuestCanonPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.questId != widget.questId || oldWidget.canonId != widget.canonId) {
      _setup();
    }
  }

  Widget _placeholder(BuildContext context, {bool error = false}) => ColoredBox(
    color: Theme.of(context).colorScheme.primary.withValues(alpha: .08),
    child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
      const Icon(Icons.image_not_supported_outlined, size: 20),
      Text(error ? 'Gagal load foto' : 'Foto belum ada',
        textAlign: TextAlign.center, style: Theme.of(context).textTheme.labelSmall),
    ])),
  );

  Widget _photo(DocumentSnapshot<Map<String, dynamic>> doc) {
    final id = doc.data()?['photoId']?.toString() ?? '';
    final photo = id.isEmpty ? _placeholder(context) : CanonPhoto(
      key: ValueKey(id), photoId: id, compact: !widget.showOpen,
    );
    if (!widget.showOpen) return photo;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SizedBox(height: 180, child: ClipRRect(
        borderRadius: BorderRadius.circular(12), child: photo)),
      const SizedBox(height: 10),
      OutlinedButton.icon(
        onPressed: () => Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => LoreCardScreen(canonId: doc.id))),
        icon: const Icon(Icons.auto_awesome),
        label: const Text('Lihat Canon Event'),
      ),
    ]);
  }

  Widget _empty({bool error = false}) => widget.showOpen
      ? SizedBox(height: 90, child: _placeholder(context, error: error))
      : _placeholder(context, error: error);

  Widget _loading() => const Center(child: SizedBox(width: 20, height: 20,
    child: CircularProgressIndicator(strokeWidth: 2)));

  @override
  Widget build(BuildContext context) => StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
    stream: _direct,
    builder: (context, snapshot) {
      final doc = snapshot.data;
      if (doc != null && doc.exists) return _photo(doc);
      if (!snapshot.hasError && !snapshot.hasData) return _loading();
      return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _legacy,
        builder: (context, legacy) {
          if (legacy.hasError) return _empty(error: true);
          if (!legacy.hasData) return _loading();
          final docs = legacy.data!.docs;
          return docs.isEmpty ? _empty() : _photo(docs.first);
        },
      );
    },
  );
}

class CanonPhoto extends StatefulWidget {
  final String photoId;
  final BoxFit fit;
  final bool compact;
  const CanonPhoto({super.key, required this.photoId, this.fit = BoxFit.cover, this.compact = false});

  @override
  State<CanonPhoto> createState() => _CanonPhotoState();
}

class _CanonPhotoState extends State<CanonPhoto> {
  late Future<Uint8List?> _future;

  Future<Uint8List?> _load() async {
    if (widget.photoId.isEmpty) return null;
    return CanonService().getCanonPhoto(widget.photoId);
  }

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  @override
  void didUpdateWidget(covariant CanonPhoto oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.photoId != oldWidget.photoId) _future = _load();
  }

  Widget _missing(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    if (widget.compact) {
      return ColoredBox(color: colors.primary.withValues(alpha: .08),
        child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.image_not_supported_outlined, color: colors.primary, size: 20),
          const Text('Foto belum ke-sync', textAlign: TextAlign.center, style: TextStyle(fontSize: 10)),
        ])));
    }
    return Container(
      color: colors.primary.withValues(alpha: 0.08),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.image_not_supported_outlined,
                color: colors.primary,
                size: 30,
              ),
              const SizedBox(height: 8),
              const Text(
                'Foto belum ke-sync. Coba lagi saat online.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11),
              ),
              TextButton(onPressed: () => setState(() => _future = _load()),
                child: const Text('Coba lagi')),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List?>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final bytes = snapshot.data;
        if (snapshot.hasError || bytes == null || bytes.isEmpty) {
          return _missing(context);
        }
        return Image.memory(
          bytes,
          width: double.infinity,
          height: double.infinity,
          fit: widget.fit,
          errorBuilder: (context, error, stack) => _missing(context),
        );
      },
    );
  }
}

class LoreCardScreen extends StatefulWidget {
  final String canonId;
  const LoreCardScreen({super.key, required this.canonId});

  @override
  State<LoreCardScreen> createState() => _LoreCardScreenState();
}

class _LoreCardScreenState extends State<LoreCardScreen> {
  late final Stream<DocumentSnapshot<Map<String, dynamic>>> _stream;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _stream = CanonService().watchCanonEvent(widget.canonId);
  }

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _edit(Map<String, dynamic> data) async {
    if (_busy) return;
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => EditLoreCardScreen(canonId: widget.canonId, data: data),
      ),
    );
    if (mounted && changed == true) _message('Memory updated!');
  }

  Future<void> _delete() async {
    if (_busy) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus memory ini?'),
        content: const Text(
          'This removes the LoreCard and its private photo. Your quest stays completed. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Simpan aja'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (!mounted || confirm != true) return;
    setState(() => _busy = true);
    try {
      final cleaned = await VaultService().deleteMemory(widget.canonId);
      if (!mounted) return;
      _message(
        cleaned
            ? 'Memory deleted.'
            : 'Memory deleted. Photo cleanup will retry when you reopen DAYLO.',
      );
      Navigator.of(context).pop();
    } catch (e) {
      debugPrint('Delete memory error: $e');
      if (mounted) _message('Unable to delete memory. Try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('LoreCard')),
      body: SafeArea(
        child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: _stream,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Center(child: Text('Memory gagal di-load.'));
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final data = snapshot.data!.data();
            if (data == null) {
              return const Center(
                child: Text('Memory ini udah ga tersedia.'),
              );
            }
            final story = _value(data, 'story');
            final location = _value(data, 'location');
            final mood = VaultService.moods[_value(data, 'mood')];
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    Text(
                      'A CANON EVENT',
                      style: GoogleFonts.spaceMono(
                        fontSize: 11,
                        letterSpacing: 1.2,
                        color: colors.primary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _value(data, 'title', 'Untitled memory'),
                      style: theme.textTheme.headlineLarge,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _dateLabel(data['completedAt']),
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 20),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: AspectRatio(
                        aspectRatio: 1,
                        child: CanonPhoto(
                          photoId: _value(data, 'photoId'),
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        Chip(label: Text(_sourceLabel(_value(data, 'source')))),
                        Chip(
                          label: Text(
                            _categories[_value(data, 'category')] ?? 'Personal',
                          ),
                        ),
                        Chip(
                          label: Text(
                            '${data['people'] ?? 1} ${(data['people'] ?? 1) == 1 ? 'person' : 'people'}',
                          ),
                        ),
                        if (mood != null) Chip(label: Text(mood)),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: colors.surface,
                        border: _outline(context),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Where I went',
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            location.isEmpty ? 'No location added.' : location,
                          ),
                          const SizedBox(height: 20),
                          Text('Cerita gueh', style: theme.textTheme.titleMedium),
                          const SizedBox(height: 8),
                          Text(
                            story.isEmpty ? 'No story added yet.' : story,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              height: 1.6,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: _busy ? null : () => _edit(data),
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Edit LoreCard'),
                    ),
                    const SizedBox(height: 12),
                    ReplaceCanonPhotoButton(canonId: widget.canonId),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _busy ? null : _delete,
                      icon: const Icon(Icons.delete_outline),
                      label: Text(_busy ? 'Deleting...' : 'Hapus LoreCard'),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class EditLoreCardScreen extends StatefulWidget {
  final String canonId;
  final Map<String, dynamic> data;
  const EditLoreCardScreen({
    super.key,
    required this.canonId,
    required this.data,
  });

  @override
  State<EditLoreCardScreen> createState() => _EditLoreCardScreenState();
}

class _EditLoreCardScreenState extends State<EditLoreCardScreen> {
  late final TextEditingController _location;
  late final TextEditingController _story;
  String? _mood;
  DayloPlace? _selectedPlace;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _location = TextEditingController(text: _value(widget.data, 'location'));
    _story = TextEditingController(text: _value(widget.data, 'story'));
    final mood = _value(widget.data, 'mood');
    _mood = VaultService.moods.containsKey(mood) ? mood : null;
  }

  @override
  void dispose() {
    _location.dispose();
    _story.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    try {
      await VaultService().updateMemory(
        canonId: widget.canonId,
        location: _location.text,
        selectedPlace: _selectedPlace,
        story: _story.text,
        mood: _mood,
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      debugPrint('Edit memory error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal save perubahan. Coba lagi.')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Edit LoreCard')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Text(
                  'Edit memory kamu.',
                  style: theme.textTheme.headlineLarge,
                ),
                const SizedBox(height: 10),
                Text(
                  _value(widget.data, 'title'),
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 24),
                TextField(
                  controller: _location,
                  onChanged: (_) => setState(() => _selectedPlace = null),
                  enabled: !_busy,
                  maxLength: 100,
                  decoration: const InputDecoration(
                    labelText: 'Lokasi',
                    prefixIcon: Icon(Icons.location_on_outlined),
                  ),
                ),
                TextButton.icon(
                  onPressed: _busy ? null : () async {
                    final place = await Navigator.of(context).push<DayloPlace>(
                      MaterialPageRoute(builder: (_) => LocationPicker(initialQuery: _location.text)),
                    );
                    if (!mounted || place == null) return;
                    setState(() {
                      _selectedPlace = place;
                      _location.text = place.name;
                    });
                  },
                  icon: const Icon(Icons.map_outlined),
                  label: Text(_selectedPlace == null ? 'Cari di Maps' : '✓ Lokasi terpilih'),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _story,
                  enabled: !_busy,
                  maxLength: 500,
                  maxLines: 5,
                  decoration: const InputDecoration(
                    labelText: 'Cerita kamu',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 20),
                Text('Gimana vibes-nya?', style: theme.textTheme.titleMedium),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('Skip mood'),
                      selected: _mood == null,
                      onSelected: _busy
                          ? null
                          : (_) => setState(() => _mood = null),
                    ),
                    for (final mood in VaultService.moods.entries)
                      ChoiceChip(
                        label: Text(mood.value),
                        selected: _mood == mood.key,
                        onSelected: _busy
                            ? null
                            : (selected) => setState(
                                () => _mood = selected ? mood.key : null,
                              ),
                      ),
                  ],
                ),
                const SizedBox(height: 28),
                ElevatedButton(
                  onPressed: _busy ? null : _save,
                  child: Text(_busy ? 'Saving...' : 'Save perubahan'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

