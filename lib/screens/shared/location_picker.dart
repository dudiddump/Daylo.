import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../services/geoapify_places_service.dart';

class LocationPicker extends StatefulWidget {
  final String initialQuery;
  final bool areaMode;
  const LocationPicker({super.key, this.initialQuery = '', this.areaMode = false});

  @override
  State<LocationPicker> createState() => _LocationPickerState();
}

class _LocationPickerState extends State<LocationPicker> {
  final _service = GeoapifyPlacesService();
  late final _query = TextEditingController(text: widget.initialQuery);
  List<DayloPlace> _places = [];
  DayloPlace? _selected;
  bool _loading = false;
  String? _message;
  int _request = 0;

  @override
  void initState() {
    super.initState();
    if (geoapifyKey.isNotEmpty && widget.initialQuery.trim().length >= 3) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _search();
      });
    }
  }

  @override
  void dispose() {
    _request++;
    _query.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final query = _query.text.trim();
    if (query.length < 3) {
      setState(() => _message = widget.areaMode ? 'Ketik kota atau destinasi.' : 'Ketik nama tempat dan kota.');
      return;
    }
    final request = ++_request;
    setState(() {
      _loading = true;
      _message = null;
      _selected = null;
      _places = [];
    });
    try {
      final results = await _service.searchLocation(query);
      if (!mounted || request != _request) return;
      setState(() {
        _places = results;
        if (results.isEmpty) _message = 'Belum ketemu. Coba tambah kota atau alamat.';
      });
    } catch (_) {
      if (!mounted || request != _request) return;
      setState(() => _message = geoapifyKey.isEmpty
          ? (widget.areaMode ? 'Search Maps belum connect. Pilih preset area dulu.' : 'Search Maps belum connect. Kamu masih bisa isi lokasi manual.')
          : 'Search lokasi gagal. Coba lagi.');
    } finally {
      if (mounted && request == _request) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final selected = _selected;
    return Scaffold(
      appBar: AppBar(title: Text(widget.areaMode ? 'Pilih area Indonesia' : 'Pilih tempat')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            TextField(
              controller: _query,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _search(),
              decoration: InputDecoration(
                hintText: widget.areaMode ? 'Kota, kabupaten atau destinasi' : 'Nama tempat, kota atau alamat',
                suffixIcon: IconButton(onPressed: _loading ? null : _search,
                  icon: const Icon(Icons.search)),
              ),
            ),
            const SizedBox(height: 12),
            if (_loading) const LinearProgressIndicator(),
            if (_message != null) Text(_message!),
            if (selected != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.network(_service.mapPreview(selected).toString(),
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text('Preview map belum tersedia. Cek lokasi di Google Maps.'),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              const Text('Map: Geoapify · © OpenStreetMap contributors'),
              Text(selected.address),
              TextButton.icon(
                onPressed: () async {
                  try {
                    if (await launchUrl(selected.mapsUri, mode: LaunchMode.externalApplication)) return;
                  } catch (_) {}
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Maps gagal dibuka.')));
                  }
                },
                icon: const Icon(Icons.map_outlined),
                label: const Text('Buka Google Maps'),
              ),
              ElevatedButton.icon(
                onPressed: () => Navigator.pop(context, selected),
                icon: const Icon(Icons.check),
                label: const Text('Pakai lokasi ini'),
              ),
              const SizedBox(height: 12),
            ],
            for (final place in _places)
              Card(
                child: ListTile(
                  leading: Icon(selected?.id == place.id ? Icons.check_circle : Icons.place_outlined),
                  title: Text(place.name),
                  subtitle: Text(place.address),
                  onTap: () {
                    if (widget.areaMode) {
                      Navigator.pop(context, place);
                    } else {
                      setState(() => _selected = place);
                    }
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
