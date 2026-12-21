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

/// Explicit date, start and end controls for both Duo and Group plans.
class SharedScheduleFields extends StatelessWidget {
  const SharedScheduleFields({super.key, required this.start, required this.end,
    required this.onChanged, this.enabled = true});

  final DateTime? start, end;
  final void Function(DateTime start, DateTime end) onChanged;
  final bool enabled;

  DateTime _defaultStart() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day, now.hour + 1);
  }

  Duration get _duration {
    final s = start;
    final e = end;
    return s != null && e != null && e.isAfter(s)
        ? e.difference(s) : const Duration(hours: 1);
  }

  Future<void> _date(BuildContext context) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final current = start ?? _defaultStart();
    final initial = current.isBefore(today) ? today : current;
    final selected = await showDatePicker(
      context: context, initialDate: initial,
      firstDate: today, lastDate: DateTime(now.year + 2, now.month, now.day),
    );
    if (selected == null || !context.mounted) return;
    final next = DateTime(selected.year, selected.month, selected.day, current.hour, current.minute);
    onChanged(next, next.add(_duration));
  }

  Future<void> _start(BuildContext context) async {
    final current = start ?? _defaultStart();
    final time = await showTimePicker(context: context,
      initialTime: TimeOfDay.fromDateTime(current));
    if (time == null || !context.mounted) return;
    final next = DateTime(current.year, current.month, current.day, time.hour, time.minute);
    onChanged(next, next.add(_duration));
  }

  Future<void> _end(BuildContext context) async {
    final current = start ?? _defaultStart();
    final next = await pickSharedEnd(context, current, end ?? current.add(_duration));
    if (next == null || !context.mounted) return;
    onChanged(current, next);
  }

  @override
  Widget build(BuildContext context) {
    String clock(DateTime? value) => value == null ? 'Pilih jam' : TimeOfDay.fromDateTime(value).format(context);
    final s = start;
    final e = end;
    final overnight = s != null && e != null &&
        (s.year != e.year || s.month != e.month || s.day != e.day);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      OutlinedButton.icon(
        onPressed: enabled ? () => _date(context) : null,
        icon: const Icon(Icons.calendar_today_outlined, size: 18),
        label: Text(s == null ? 'Pilih tanggal' : MaterialLocalizations.of(context).formatCompactDate(s)),
      ),
      const SizedBox(height: 8),
      Row(children: [
        Expanded(child: OutlinedButton(
          onPressed: enabled ? () => _start(context) : null,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('Mulai'), Text(clock(s)),
          ]),
        )),
        const SizedBox(width: 8),
        Expanded(child: OutlinedButton(
          onPressed: enabled ? () => _end(context) : null,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('Selesai'), Text(clock(e)),
          ]),
        )),
      ]),
      if (overnight)
        Text('Selesai keesokan harinya', style: Theme.of(context).textTheme.bodySmall),
    ]);
  }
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
