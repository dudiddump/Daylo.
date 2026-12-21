import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/canon_service.dart';

import '../../core/constants/activity_presentation.dart';
import '../../services/geoapify_places_service.dart';
import 'daylo_maps_area.dart';

class _CachedPlaces {
  final DateTime time;
  final List<DayloPlace> items;
  _CachedPlaces(this.items) : time = DateTime.now();
}

class LivePlacesPanel extends StatefulWidget {
  final String activityId, mapsQuery, searchText;
  final bool autoSearch;
  final ValueChanged<DayloPlace>? onChoose;
  const LivePlacesPanel({
    super.key,
    required this.activityId,
    required this.mapsQuery,
    this.autoSearch = false,
    this.searchText = '',
    this.onChoose,
  });
  @override
  State<LivePlacesPanel> createState() => _LivePlacesPanelState();
}

class _LivePlacesPanelState extends State<LivePlacesPanel> {
  static final _cache = <String, _CachedPlaces>{};
  late final _visits = CanonService().watchCanonEvents();
  final _resultsScroll = ScrollController();
  bool _loading = false, _searched = false;
  String? _error;
  List<DayloPlace> _places = [];
  int _request = 0;
  int _nextOffset = 0;
  bool _hasMore = false;
  static const _pageSize = 40;
  static const _maxResults = 200;
  bool get _exact => dayloIsCoordinates(widget.mapsQuery);
  bool get _supported =>
      dayloPlaceCategories.containsKey(widget.activityId) && !_exact;
  @override
  void initState() {
    super.initState();
    dayloMapsArea.addListener(_reset);
    if (widget.autoSearch && _supported) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_loading && !_searched) {
          _search();
        }
      });
    }
  }

  @override
  void didUpdateWidget(covariant LivePlacesPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.activityId != widget.activityId ||
        oldWidget.mapsQuery != widget.mapsQuery) {
      _reset();
    }
  }

  void _reset() {
    _request++;
    if (!mounted) {
      return;
    }
    setState(() {
      _loading = false;
      _searched = false;
      _places = [];
      _nextOffset = 0;
      _hasMore = false;
      _error = null;
    });
    if (widget.autoSearch && _supported) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_loading && !_searched) {
          _search();
        }
      });
    }
  }

  @override
  void dispose() {
    _request++;
    dayloMapsArea.removeListener(_reset);
    _resultsScroll.dispose();
    super.dispose();
  }

  Future<void> _search({bool refresh = false, bool more = false}) async {
    if (!_supported || _loading) {
      return;
    }
    final request = ++_request;
    final area = dayloMapsArea.value;
    final cacheKey = '${dayloPlaceCategories[widget.activityId]}:$area';
    final offset = more ? _nextOffset : 0;
    if (more && (!_hasMore || offset >= _maxResults)) return;
    final cached = _cache[cacheKey];
    if (!more && !refresh &&
        cached != null &&
        DateTime.now().difference(cached.time) < const Duration(minutes: 5)) {
      setState(() {
        _places = cached.items;
        _nextOffset = _pageSize;
        _hasMore = cached.items.length >= _pageSize;
        _searched = true;
        _error = null;
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
      if (!more) {
        _places = [];
        _searched = false;
        _nextOffset = 0;
        _hasMore = false;
      }
    });
    try {
      final result = await GeoapifyPlacesService().search(
        activityId: widget.activityId,
        area: area,
        offset: offset,
      );
      if (!more) {
        if (_cache.length >= 24) _cache.remove(_cache.keys.first);
        _cache[cacheKey] = _CachedPlaces(result);
      }
      if (!mounted || request != _request) {
        return;
      }
      setState(() {
        _places = more ? {for (final p in [..._places, ...result]) p.id: p}.values.toList() : result;
        _nextOffset = offset + _pageSize;
        _hasMore = result.length >= _pageSize && _nextOffset < _maxResults;
        _searched = true;
      });
    } catch (_) {
      if (!mounted || request != _request) {
        return;
      }
      setState(
        () => _error = geoapifyKey.isEmpty
            ? 'Place search is not connected yet.'
            : 'Couldn’t load places. Please try again.',
      );
    } finally {
      if (mounted && request == _request) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _open(Uri uri) async {
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        return;
      }
    } catch (_) {
      /* User-facing fallback below. */
    }
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Unable to open link.')));
    }
  }

  int visitCount(DayloPlace p, List<QueryDocumentSnapshot<Map<String, dynamic>>> visits) {
    return countPlaceVisits(p, visits.map((doc) => doc.data()));
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: _visits,
    builder: (context, snapshot) => _buildPlaces(context,
        snapshot.hasError ? [] : snapshot.data?.docs ?? []),
  );

  Widget _buildPlaces(BuildContext context, List<QueryDocumentSnapshot<Map<String, dynamic>>> visits) {
    final theme = Theme.of(context);
    final query = widget.searchText.trim().toLowerCase();
    final results = _places
        .where((p) => '${p.name} ${p.address}'.toLowerCase().contains(query))
        .toList();
    return Material(
      type: MaterialType.transparency,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_exact) ...[
            OutlinedButton.icon(
              onPressed: () => dayloOpenMaps(context, widget.mapsQuery),
              icon: const Icon(Icons.map_outlined),
              label: const Text('Buka lokasi di Maps'),
            ),
          ] else if (!_supported) ...[
            Text('Spot lain di Maps', style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              'Discover places for this adventure on Google Maps.',
              style: theme.textTheme.bodySmall,
            ),
          ] else ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    _searched
                        ? '${results.length} places'
                        : 'Places to explore',
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                if (_searched)
                  IconButton(
                    tooltip: 'Refresh tempat',
                    onPressed: _loading ? null : () => _search(refresh: true),
                    icon: const Icon(Icons.refresh, size: 20),
                  ),
              ],
            ),
            Text(
              '${dayloAreaLabel(dayloMapsArea.value)} · Harga venue belum diverifikasi',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 10),
            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(child: CircularProgressIndicator()),
              ),
            if (!_loading && !_searched)
              OutlinedButton.icon(
                onPressed: _search,
                icon: const Icon(Icons.search),
                label: Text(_error == null ? 'Cari tempat' : 'Coba lagi'),
              ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  _error!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ),
            if (_searched && results.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Text(
                  'No matching places in the loaded results. Load more or try a different area.',
                ),
              ),
            if (results.isNotEmpty)
              Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: theme.colorScheme.onSurface.withValues(alpha: .12)),
                ),
                child: SizedBox(
                  height: (results.length * 122.0).clamp(100.0,
                      (MediaQuery.sizeOf(context).height * .38).clamp(180.0, 300.0)).toDouble(),
                  child: Scrollbar(
                    controller: _resultsScroll,
                    thumbVisibility: results.length > 2,
                    child: ListView.separated(
                      controller: _resultsScroll,
                      primary: false,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      itemCount: results.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final p = results[index];
                        return ListTile(
                contentPadding: const EdgeInsets.symmetric(vertical: 5),
                leading: Container(
                  width: 46,
                  height: 46,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withValues(alpha: .09),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    dayloEmoji(widget.activityId),
                    style: const TextStyle(fontSize: 24),
                  ),
                ),
                title: Text(p.name, style: theme.textTheme.titleSmall),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (p.address.isNotEmpty)
                        Text(
                          p.address,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall,
                        ),
                      Text(
                        [
                          if (p.distance != null)
                            '${(p.distance! / 1000).toStringAsFixed(1)} km from area center',
                          'Check price',
                        ].join(' · '),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      if (visitCount(p, visits) > 0)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text('✓ Visited · ${visitCount(p, visits)}x',
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: theme.colorScheme.primary,
                            )),
                        ),
                      if (widget.onChoose != null)
                        Text(
                          'Plan this quest',
                          style: theme.textTheme.bodySmall,
                        ),
                    ],
                  ),
                ),
                onTap: () {
                  if (widget.onChoose != null) {
                    widget.onChoose!(p);
                  } else {
                    _open(p.mapsUri);
                  }
                },
                trailing: IconButton(
                  tooltip: 'Lihat di Maps',
                  onPressed: () => _open(p.mapsUri),
                  icon: const Icon(Icons.map_outlined, size: 20),
                ),
              );
                      },
                    ),
                  ),
                ),
              ),
            if (_searched && _hasMore) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _loading ? null : () => _search(more: true),
                icon: const Icon(Icons.add),
                label: const Text('Load spot lagi'),
              ),
            ],
            if (_searched)
              Wrap(
                spacing: 8,
                children: [
                  TextButton(
                    onPressed: () =>
                        _open(Uri.parse('https://www.geoapify.com/')),
                    child: Text(
                      'Powered by Geoapify',
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                  TextButton(
                    onPressed: () => _open(
                      Uri.parse('https://www.openstreetmap.org/copyright'),
                    ),
                    child: Text(
                      '© OpenStreetMap contributors',
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
          ],
          if (!_exact && widget.mapsQuery.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: () => dayloOpenMaps(context, widget.mapsQuery),
              icon: const Icon(Icons.map_outlined, size: 20),
              label: const Text('Cari lagi di Google Maps'),
            ),
          ],
        ],
      ),
    );
  }
}

