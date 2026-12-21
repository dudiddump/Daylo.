import 'package:material_ui/material_ui.dart';

import '../../core/constants/activity_catalog.dart';
import '../../core/constants/activity_presentation.dart';
import '../../core/constants/quest_guides.dart';
import '../../models/activity.dart';
import '../../services/geoapify_places_service.dart';
import '../../services/offline_plan.dart';
import '../../services/gamification_service.dart';
import '../shared/daylo_maps_area.dart';
import '../shared/live_places_panel.dart';
import 'activity_detail_screen.dart';

const _categories = <String, String>{
  'all': 'Semua vibes',
  'nature': 'Nature',
  'food': 'Food',
  'art': 'Art',
  'sports': 'Sports',
  'wellness': 'Wellness',
  'creative': 'Creative',
  'entertainment': 'Entertainment',
  'shopping': 'Shopping',
  'travel': 'Travel',
  'learning': 'Learning',
  'social': 'Social',
  'photography': 'Photography',
  'photo': 'Photography',
};
const _budgets = <String, String>{
  'any': 'Bebas budget',
  'free': 'Free',
  'student': 'Student · Rp1–100K',
  'little': 'Little treat · Rp100–500K',
  'main': 'Main character · Rp500K+',
  'custom': 'Budget custom',
};

const _times = <int, String>{0: 'Bebas waktu', 15: '15 min', 30: '30 min', 60: '1 jam', 480: 'Seharian'};

class _ExploreFilters {
  final String area, category, party, budget;
  final int groupSize, low, high, minutes;
  final bool total;
  const _ExploreFilters({
    this.area = 'All Jakarta',
    this.category = 'all',
    this.party = 'solo',
    this.budget = 'any',
    this.groupSize = 3,
    this.minutes = 0,
    this.low = 1000,
    this.high = 100000,
    this.total = false,
  });
  int get people => party == 'solo'
      ? 1
      : party == 'duo'
      ? 2
      : groupSize;
  int get multiplier => total ? people : 1;
  String get budgetText => budget == 'custom'
      ? '${dayloMoney(low)}–${dayloMoney(high)}'
      : (_budgets[budget] ?? 'Bebas budget');
  num get cap => switch (budget) {
    'free' => 0,
    'student' => 100000,
    'little' => 500000,
    'custom' => high,
    _ => double.infinity,
  };
  bool matches(Activity a) {
    if (!a.fitsMinutes(minutes)) return false;
    if (category != 'all' &&
        a.category != category &&
        !(category == 'photography' && a.category == 'photo')) {
      return false;
    }
    if (!a.companions.contains(party) ||
        people < (questGuides[a.id]?.minimumPeople ?? 1)) {
      return false;
    }
    return budget == 'custom'
        ? dayloMatchesRange(
            a.id,
            a.minCost,
            a.maxCost,
            low,
            high,
            multiplier: multiplier,
          )
        : dayloMatchesBudget(
            a.id,
            a.minCost,
            a.maxCost,
            budget,
            multiplier: multiplier,
          );
  }
}

class ExploreScreen extends StatefulWidget {
  final Map<String, dynamic> profile;
  final OfflinePlan plan;
  const ExploreScreen({super.key, required this.profile, this.plan = const OfflinePlan()});
  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  late _ExploreFilters _filters;
  final _search = TextEditingController();
  bool _showPlaces = true;
  String? _activityId = 'food_01';
  @override
  void initState() {
    super.initState();
    _filters = _ExploreFilters(area: dayloMapsArea.value, minutes: widget.plan.initialMinutes, budget: widget.plan.initialBudget);
    if (_filters.minutes > 0) _showPlaces = false;
    dayloMapsArea.addListener(_syncArea);
  }

  void _syncArea() {
    final area = dayloMapsArea.value;
    if (!mounted || area == _filters.area) {
      return;
    }
    setState(
      () => _filters = _ExploreFilters(
        area: area,
        category: _filters.category,
        party: _filters.party,
        budget: _filters.budget,
        groupSize: _filters.groupSize,
        low: _filters.low,
        high: _filters.high,
        total: _filters.total,
        minutes: _filters.minutes,
      ),
    );
  }

  @override
  void didUpdateWidget(covariant ExploreScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.plan.barrier != widget.plan.barrier) {
      _filters = _ExploreFilters(area: _filters.area, category: _filters.category,
        party: _filters.party, budget: widget.plan.initialBudget, groupSize: _filters.groupSize,
        low: _filters.low, high: _filters.high, total: _filters.total, minutes: widget.plan.initialMinutes);
      if (_filters.minutes > 0) _showPlaces = false;
    }
  }

  @override
  void dispose() {
    dayloMapsArea.removeListener(_syncArea);
    _search.dispose();
    super.dispose();
  }

  List<Activity> get _matches {
    final rawVibes = widget.profile['vibePreferences'];
    final vibes = rawVibes is List ? rawVibes.whereType<String>().toList() : <String>[];
    final result = ActivityCatalog.activities.where(_filters.matches).toList();
    result.sort((a, b) {
      int score(Activity a) => (vibes.contains(a.category) ? 2 : 0) + (widget.plan.preferredCategories.contains(a.category) ? 1 : 0);
      final diff = score(b) - score(a);
      return diff == 0 ? a.title.compareTo(b.title) : diff;
    });
    return result;
  }

  String _placeLabel(Activity a) {
    final kind = dayloPlaceCategories[a.id];
    return switch (kind) {
      'leisure.park' => '🌳 Parks & gardens',
      'beach' => '🏖️ Pantai',
      'natural.mountain,leisure.park.nature_reserve' => '🥾 Hiking & nature',
      'camping.camp_site' => '⛺ Camping grounds',
      'leisure.park.garden' => '🌿 Gardens',
      'education.library' => '📚 Libraries',
      'sport.sports_hall,sport.sports_centre' => '🏸 Sports venues',
      _ => a.displayTitle,
    };
  }

  List<Activity> _placeChoices(List<Activity> activities) {
    final byCategory = <String, Activity>{};
    for (final a in activities) {
      final category = dayloPlaceCategories[a.id];
      if (category == null) continue;
      byCategory.putIfAbsent(category, () => a);
    }
    return byCategory.values.toList();
  }

  Future<void> _choosePlace(Activity activity, DayloPlace place, List<Activity> activities) async {
    final category = dayloPlaceCategories[activity.id];
    final choices = activities.where((a) => dayloPlaceCategories[a.id] == category).toList();
    if (choices.length < 2) {
      _openActivity(activity, place: place);
      return;
    }
    final selected = await showModalBottomSheet<Activity>(
      context: context,
      useSafeArea: true,
      builder: (ctx) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.all(16),
        children: [
          Text('Pilih adventure', style: Theme.of(ctx).textTheme.titleLarge),
          for (final a in choices)
            ListTile(title: Text(a.displayTitle), subtitle: Text(a.priceLabel),
              onTap: () => Navigator.pop(ctx, a)),
        ],
      ),
    );
    if (mounted && selected != null) _openActivity(selected, place: place);
  }

  Activity? _selected(List<Activity> items) {
    for (final a in items) {
      if (a.id == _activityId) {
        return a;
      }
    }
    for (final a in items) {
      if (dayloPlaceCategories.containsKey(a.id)) {
        return a;
      }
    }
    return items.isEmpty ? null : items.first;
  }

  Future<void> _openFilters() async {
    final selected = await showModalBottomSheet<_ExploreFilters>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _FilterSheet(initial: _filters),
    );
    if (selected == null || !mounted) {
      return;
    }
    setState(() { _filters = selected; if (selected.minutes > 0 && selected.minutes <= 30) _showPlaces = false; });
    dayloMapsArea.value = selected.area;
  }

  void _switch(bool places) {
    if (places == _showPlaces) {
      return;
    }
    setState(() {
      _showPlaces = places;
      _search.clear();
    });
  }

  void _openActivity(Activity activity, {DayloPlace? place}) {
    dayloMapsArea.value = _filters.area;
    // Keep the selected venue name and ID in addition to the map coordinates.
    final selected = place == null
        ? activity
        : Activity(
            id: activity.id,
            title: activity.title,
            category: activity.category,
            description:
                '${activity.description}\n\nPlanned place: ${place.name}${place.address.isEmpty ? '' : '\n${place.address}'}',
            minCost: activity.minCost,
            maxCost: activity.maxCost,
            duration: activity.duration,
            mapsQuery: '${place.lat},${place.lon}',
            companions: activity.companions,
          );
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            ActivityDetailScreen(
              activity: selected,
              people: _filters.people,
              plannedLocation: place?.name,
              plannedPlaceId: place?.id,
            ),
      ),
    );
  }

  Widget _tab(String text, bool places) {
    final theme = Theme.of(context);
    final active = _showPlaces == places;
    return Expanded(
      child: InkWell(
        onTap: () => _switch(places),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 13),
              child: Text(
                text,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: active
                      ? theme.colorScheme.primary
                      : theme.colorScheme.onSurfaceVariant,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
            Container(
              height: 2,
              color: active
                  ? theme.colorScheme.primary
                  : theme.colorScheme.outlineVariant,
            ),
          ],
        ),
      ),
    );
  }

  Widget _adventure(Activity a) {
    final theme = Theme.of(context);
    final over =
        dayloPriceKind(a.id, a.minCost, a.maxCost) ==
            DayloPriceKind.estimated &&
        a.maxCost * _filters.multiplier > _filters.cap;
    return Column(
      children: [
        ListTile(
          contentPadding: const EdgeInsets.symmetric(vertical: 6),
          leading: _ActivityIcon(emoji: dayloEmoji(a.id)),
          title: Text(a.title, style: theme.textTheme.titleSmall),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  dayloPriceLabel(
                    a.id,
                    a.minCost,
                    a.maxCost,
                    multiplier: _filters.multiplier,
                  ),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
                Text('${a.duration} · +${GameStats.pointsForSource('outside')} LP', style: theme.textTheme.bodySmall),
                if (over)
                  Text(
                    'Beberapa opsi di atas budget kamu.',
                    style: theme.textTheme.bodySmall,
                  ),
              ],
            ),
          ),
          trailing: const Icon(Icons.chevron_right, size: 20),
          onTap: () => _openActivity(a),
        ),
        const Divider(height: 1),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final activities = _matches;
    final placeChoices = _placeChoices(activities);
    final chosen = _selected(placeChoices);
    final grouped = chosen == null ? false : activities.where((a) => dayloPlaceCategories[a.id] == dayloPlaceCategories[chosen.id]).length > 1;
    final query = _search.text.trim().toLowerCase();
    final ideas = activities
        .where(
          (a) => '${a.title} ${a.category} ${a.description}'
              .toLowerCase()
              .contains(query),
        )
        .toList();
    final party = _filters.party == 'group'
        ? '${_filters.people} people'
        : _filters.party == 'duo'
        ? 'Duo'
        : 'Solo';
    return Material(
      type: MaterialType.transparency,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        children: [
          Text(
            'The Outside.',
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Cari spot seru buat keluar hari ini.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextButton.icon(
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    alignment: Alignment.centerLeft,
                  ),
                  onPressed: _openFilters,
                  icon: const Icon(Icons.location_on_outlined, size: 20),
                  label: Text(dayloAreaLabel(_filters.area), overflow: TextOverflow.ellipsis),
                ),
              ),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
                onPressed: _openFilters,
                icon: const Icon(Icons.tune, size: 18),
                label: const Text('Filters'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final value in [
                _categories[_filters.category] ?? _filters.category,
                if (_filters.minutes > 0) _times[_filters.minutes]!,
                _filters.budgetText,
                party,
                if (_filters.total) 'Total budget',
              ])
                ActionChip(
                  label: Text(value, style: theme.textTheme.bodySmall),
                  onPressed: _openFilters,
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text('Punya waktu berapa lama?', style: theme.textTheme.titleSmall),
          const SizedBox(height: 6),
          Wrap(spacing: 6, runSpacing: 4, children: [
            for (final item in _times.entries)
              ChoiceChip(label: Text(item.value), selected: _filters.minutes == item.key,
                onSelected: (_) => setState(() {
                  _filters = _ExploreFilters(area: _filters.area, category: _filters.category,
                    party: _filters.party, budget: _filters.budget, groupSize: _filters.groupSize,
                    low: _filters.low, high: _filters.high, total: _filters.total, minutes: item.key);
                  if (item.key <= 30 && item.key > 0) _showPlaces = false;
                  _search.clear();
                })),
          ]),
          const SizedBox(height: 10),
          Row(children: [_tab('Places', true), _tab('Adventures', false)]),
          const SizedBox(height: 16),
          TextField(
            controller: _search,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: _showPlaces
                  ? 'Cari spot di sini'
                  : 'Cari adventure',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: query.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () => setState(() => _search.clear()),
                      icon: const Icon(Icons.close, size: 18),
                    ),
              isDense: true,
            ),
          ),
          const SizedBox(height: 20),
          if (_showPlaces) ...[
            if (chosen == null) ...[
              const _EmptyState(message: 'Belum ada spot yang cocok sama filter ini.'),
              OutlinedButton(onPressed: () => _switch(false), child: const Text('Cek Adventures aja')),
            ]
            else ...[
              Text('Cari tempat', style: theme.textTheme.titleMedium),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                key: ValueKey(chosen.id),
                initialValue: chosen.id,
                isExpanded: true,
                decoration: const InputDecoration(isDense: true),
                items: placeChoices
                    .map(
                      (a) => DropdownMenuItem(
                        value: a.id,
                        child: Text(
                          _placeLabel(a),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (value) => setState(() {
                  _activityId = value;
                  _search.clear();
                }),
              ),
              const SizedBox(height: 8),
              Text(
                grouped ? 'Pilih adventure setelah pilih tempat.' : dayloPriceLabel(
                  chosen.id,
                  chosen.minCost,
                  chosen.maxCost,
                  multiplier: _filters.multiplier,
                ),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
              if (!grouped && dayloPriceKind(chosen.id, chosen.minCost, chosen.maxCost) ==
                      DayloPriceKind.estimated &&
                  chosen.maxCost * _filters.multiplier > _filters.cap)
                Text(
                  'Beberapa opsi di atas budget kamu.',
                  style: theme.textTheme.bodySmall,
                ),
              const SizedBox(height: 16),
              LivePlacesPanel(
                key: ValueKey('${chosen.id}:${_filters.area}'),
                activityId: chosen.id,
                mapsQuery: chosen.mapsQuery,
                autoSearch: true,
                searchText: query,
                onChoose: (place) => _choosePlace(chosen, place, activities),
              ),
            ],
          ] else ...[
            Text(
              '${ideas.length} adventures',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            if (ideas.isEmpty)
              const _EmptyState(
                message: 'Belum ada adventure yang cocok. Coba ganti filter.',
              ),
            for (final a in ideas) _adventure(a),
          ],
        ],
      ),
    );
  }
}

class _ActivityIcon extends StatelessWidget {
  final String emoji;
  const _ActivityIcon({required this.emoji});
  @override
  Widget build(BuildContext context) => Container(
    width: 46,
    height: 46,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.primary.withValues(alpha: .09),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(emoji, style: const TextStyle(fontSize: 24)),
  );
}

class _EmptyState extends StatelessWidget {
  final String message;
  const _EmptyState({required this.message});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 24),
    child: Column(
      children: [
        Icon(
          Icons.search_off,
          size: 32,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        const SizedBox(height: 8),
        Text(message, textAlign: TextAlign.center),
      ],
    ),
  );
}

class _FilterSheet extends StatefulWidget {
  final _ExploreFilters initial;
  const _FilterSheet({required this.initial});
  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late String _area = widget.initial.area,
      _category = widget.initial.category,
      _party = widget.initial.party,
      _budget = widget.initial.budget;
  late int _group = widget.initial.groupSize;
  late int _minutes = widget.initial.minutes;
  late bool _total = widget.initial.total;
  late final _min = TextEditingController(text: '${widget.initial.low}');
  late final _max = TextEditingController(text: '${widget.initial.high}');
  String? _error;
  @override
  void dispose() {
    _min.dispose();
    _max.dispose();
    super.dispose();
  }

  void _apply() {
    final low = int.tryParse(_min.text.trim()),
        high = int.tryParse(_max.text.trim());
    if (_budget == 'custom' &&
        (low == null || high == null || low < 0 || high < low)) {
      setState(
        () => _error = 'Enter a valid price range, for example 1000–100000.',
      );
      return;
    }
    Navigator.pop(
      context,
      _ExploreFilters(
        area: _area,
        category: _category,
        party: _party,
        budget: _budget,
        groupSize: _group,
        low: low ?? 1000,
        high: high ?? 100000,
        total: _total,
        minutes: _minutes,
      ),
    );
  }

  Widget _dropdown(
    String label,
    String value,
    Map<String, String> items,
    ValueChanged<String?> change,
  ) => DropdownButtonFormField<String>(
    key: ValueKey('$label:$value'),
    initialValue: value,
    isExpanded: true,
    decoration: InputDecoration(labelText: label),
    items: items.entries
        .map(
          (e) => DropdownMenuItem(
            value: e.key,
            child: Text(e.value, overflow: TextOverflow.ellipsis),
          ),
        )
        .toList(),
    onChanged: change,
  );
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: FractionallySizedBox(
        heightFactor: .86,
        child: Material(
          color: theme.colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Atur plan sesuai mood kamu.',
                        style: theme.textTheme.titleLarge,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  children: [
                    DayloAreaField(
                      area: _area,
                      onChanged: (value) => setState(() => _area = value),
                    ),
                    const SizedBox(height: 16),
                    _dropdown(
                      'Vibe',
                      _category,
                      Map<String, String>.of(_categories)..remove('photo'),
                      (v) {
                        if (v != null) {
                          setState(() => _category = v);
                        }
                      },
                    ),
                    const SizedBox(height: 18),
                    _dropdown('Waktu luang', '$_minutes', {for (final entry in _times.entries) '${entry.key}': entry.value}, (v) { if (v != null) setState(() => _minutes = int.parse(v)); }),
                    const SizedBox(height: 16),
                    Text("Mau bareng siapa?", style: theme.textTheme.titleSmall),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final p in ['solo', 'duo', 'group'])
                          ChoiceChip(
                            label: Text(p[0].toUpperCase() + p.substring(1)),
                            selected: _party == p,
                            onSelected: (_) => setState(() => _party = p),
                          ),
                      ],
                    ),
                    if (_party == 'group') ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Expanded(child: Text('Jumlah orang (termasuk kamu)')),
                          IconButton(
                            onPressed: _group > 3
                                ? () => setState(() => _group--)
                                : null,
                            icon: const Icon(Icons.remove),
                          ),
                          Text('$_group'),
                          IconButton(
                            onPressed: _group < 20
                                ? () => setState(() => _group++)
                                : null,
                            icon: const Icon(Icons.add),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 18),
                    _dropdown('Wallet Check', _budget, _budgets, (v) {
                      if (v != null) {
                        setState(() {
                          _budget = v;
                          _error = null;
                        });
                      }
                    }),
                    if (_budget == 'custom') ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _min,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Min (Rp)',
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextField(
                              controller: _max,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Max (Rp)',
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (_error != null)
                        Text(
                          _error!,
                          style: TextStyle(color: theme.colorScheme.error),
                        ),
                    ],
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      children: [
                        ChoiceChip(
                          label: const Text('Per orang'),
                          selected: !_total,
                          onSelected: (_) => setState(() => _total = false),
                        ),
                        ChoiceChip(
                          label: const Text('Total budget'),
                          selected: _total,
                          onSelected: (_) => setState(() => _total = true),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Harga ini estimasi. Cek harga asli tempatnya sebelum berangkat.',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      TextButton(
                        onPressed: () =>
                            Navigator.pop(context, const _ExploreFilters()),
                        child: const Text('Reset'),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: _apply,
                          child: const Text('Lihat hasil'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
