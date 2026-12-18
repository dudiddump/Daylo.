import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../services/geoapify_places_service.dart';

class LocationPicker extends StatefulWidget {
  final String initialQuery;
  const LocationPicker({super.key, this.initialQuery = ''});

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
  void dispose() {
    _request++;
    _query.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final query = _query.text.trim();
    if (query.length < 3) {
      setState(() => _message = 'Enter a place name and city.');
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
        if (results.isEmpty) _message = 'No results. Try adding a city or address.';
      });
    } catch (_) {
      if (!mounted || request != _request) return;
      setState(() => _message = geoapifyKey.isEmpty
          ? 'Geoapify key is missing. You can still enter a place manually.'
          : 'Location search failed. Try again.');
    } finally {
      if (mounted && request == _request) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final selected = _selected;
    return Scaffold(
      appBar: AppBar(title: const Text('Choose a place')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            TextField(
              controller: _query,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _search(),
              decoration: InputDecoration(
                hintText: 'Place name, city or address',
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
                    child: Text('Map preview unavailable. Open Maps to verify this location.'),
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
                      const SnackBar(content: Text('Could not open Maps.')));
                  }
                },
                icon: const Icon(Icons.map_outlined),
                label: const Text('Open in Google Maps'),
              ),
              ElevatedButton.icon(
                onPressed: () => Navigator.pop(context, selected),
                icon: const Icon(Icons.check),
                label: const Text('Use this location'),
              ),
              const SizedBox(height: 12),
            ],
            for (final place in _places)
              Card(
                child: ListTile(
                  leading: Icon(selected?.id == place.id ? Icons.check_circle : Icons.place_outlined),
                  title: Text(place.name),
                  subtitle: Text(place.address),
                  onTap: () => setState(() => _selected = place),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
