import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../services/geoapify_places_service.dart';
import 'location_picker.dart';

const dayloJakartaAreas = <String>[
  'All Jakarta',
  'Jakarta Selatan',
  'Jakarta Pusat',
  'Jakarta Barat',
  'Jakarta Timur',
  'Jakarta Utara',
];
// Session-only preference. No GPS, permissions, or database required.
final dayloMapsArea = ValueNotifier<String>('All Jakarta');

bool dayloIsCoordinates(String query) {
  final parts = query.trim().split(',');
  if (parts.length != 2) {
    return false;
  }
  final lat = double.tryParse(parts[0].trim());
  final lon = double.tryParse(parts[1].trim());
  return lat != null &&
      lon != null &&
      lat.isFinite &&
      lon.isFinite &&
      lat.abs() <= 90 &&
      lon.abs() <= 180;
}

String dayloMapsQuery(String query) {
  if (dayloIsCoordinates(query)) {
    return query.trim();
  }
  final area = dayloMapsArea.value == 'All Jakarta'
      ? 'Jakarta'
      : dayloAreaLabel(dayloMapsArea.value);
  return '${query.trim()} $area'.trim();
}

Future<void> dayloOpenMaps(BuildContext context, String query) async {
  final uri = Uri.https('www.google.com', '/maps/search/', {
    'api': '1',
    'query': dayloMapsQuery(query),
  });
  try {
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      throw StateError('Maps unavailable');
    }
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Google Maps gagal dibuka. Coba lagi.')),
      );
    }
  }
}

/// Presets work without geocoding. Search can select any returned Indonesian area.
class DayloAreaField extends StatelessWidget {
  final String area;
  final ValueChanged<String> onChanged;
  const DayloAreaField({super.key, required this.area, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final choices = {...dayloAreaCenters.keys, area};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<String>(
          initialValue: area,
          key: ValueKey(area),
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Mau ke mana?',
            prefixIcon: Icon(Icons.location_on_outlined),
          ),
          items: choices.map((value) => DropdownMenuItem(
            value: value,
            child: Text(dayloAreaLabel(value), overflow: TextOverflow.ellipsis),
          )).toList(),
          onChanged: (value) {
            if (value != null) onChanged(value);
          },
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () async {
              final place = await Navigator.of(context).push<DayloPlace>(
                MaterialPageRoute(builder: (_) => const LocationPicker(areaMode: true)),
              );
              if (context.mounted && place != null) {
                onChanged(rememberDayloArea(place));
              }
            },
            icon: const Icon(Icons.search, size: 18),
            label: const Text('Cari kota / destinasi lain'),
          ),
        ),
      ],
    );
  }
}

class DayloMapsAreaPicker extends StatelessWidget {
  const DayloMapsAreaPicker({super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<String>(
    valueListenable: dayloMapsArea,
    builder: (context, area, _) => DayloAreaField(
      area: area,
      onChanged: (value) => dayloMapsArea.value = value,
    ),
  );
}
