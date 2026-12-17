import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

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
      : dayloMapsArea.value;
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
        const SnackBar(content: Text('Unable to open Google Maps. Try again.')),
      );
    }
  }
}

class DayloMapsAreaPicker extends StatelessWidget {
  const DayloMapsAreaPicker({super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<String>(
    valueListenable: dayloMapsArea,
    builder: (context, area, _) => DropdownButtonFormField<String>(
      initialValue: area,
      key: ValueKey(area),
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Where are we going?',
        prefixIcon: Icon(Icons.location_on_outlined),
      ),
      items: dayloJakartaAreas
          .map((value) => DropdownMenuItem(value: value, child: Text(value)))
          .toList(),
      onChanged: (value) {
        if (value != null) {
          dayloMapsArea.value = value;
        }
      },
    ),
  );
}
