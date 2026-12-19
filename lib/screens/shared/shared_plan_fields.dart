import 'package:material_ui/material_ui.dart';
import '../../services/geoapify_places_service.dart';
import 'location_picker.dart';

String sharedScheduleLabel(BuildContext context, DateTime start, DateTime? end) {
  String time(DateTime date) => TimeOfDay.fromDateTime(date).format(context);
  final day = '${start.day}/${start.month}/${start.year}';
  if (end == null) return '$day · ${time(start)}';
  final sameDay = start.year == end.year && start.month == end.month && start.day == end.day;
  return '$day · ${time(start)} – ${sameDay ? '' : '${end.day}/${end.month} '}${time(end)}';
}

/// The end clock may be past midnight; in that case the end is next day.
DateTime? sharedEndFromClock(DateTime start, int hour, int minute) {
  if (hour == start.hour && minute == start.minute) return null;
  final sameDay = DateTime(start.year, start.month, start.day, hour, minute);
  return sameDay.isAfter(start)
    ? sameDay : DateTime(start.year, start.month, start.day + 1, hour, minute);
}

Future<DateTime?> pickSharedEnd(BuildContext context, DateTime start, DateTime end) async {
  final selected = await showTimePicker(
    context: context, initialTime: TimeOfDay.fromDateTime(end),
  );
  if (selected == null || !context.mounted) return null;
  final result = sharedEndFromClock(start, selected.hour, selected.minute);
  if (result == null) {
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      const SnackBar(content: Text('Choose a different end time.')));
  }
  return result;
}

class SharedPlanPlaceField extends StatelessWidget {
  const SharedPlanPlaceField({super.key, required this.controller,
    required this.selected, required this.onSelected, this.enabled = true});
  final TextEditingController controller;
  final DayloPlace? selected;
  final ValueChanged<DayloPlace?> onSelected;
  final bool enabled;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      TextFormField(
        controller: controller, maxLength: 100, enabled: enabled,
        onChanged: (_) => onSelected(null),
        decoration: const InputDecoration(labelText: 'Place (optional)'),
      ),
      TextButton.icon(
        onPressed: !enabled ? null : () async {
          final place = await Navigator.of(context).push<DayloPlace>(
            MaterialPageRoute(builder: (_) => LocationPicker(initialQuery: controller.text)),
          );
          if (!context.mounted || place == null) return;
          controller.text = place.name;
          onSelected(place);
        },
        icon: const Icon(Icons.map_outlined),
        label: Text(selected == null ? 'Find on map' : '✓ Map location selected'),
      ),
    ],
  );
}
