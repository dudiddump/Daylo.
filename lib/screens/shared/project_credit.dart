import 'package:material_ui/material_ui.dart';

/// A small project credit kept consistent across the welcome and profile screens.
class ProjectCredit extends StatelessWidget {
  const ProjectCredit({super.key});

  static const release = '2026.12.21-r3';
  static const author = 'Talitha Khansa Fahira';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Developed by $author',
          textAlign: TextAlign.center,
          style: theme.textTheme.labelMedium?.copyWith(color: colors.onSurface),
        ),
        const SizedBox(height: 3),
        Text(
          'UAS Mobile Programming',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurface),
        ),
        const SizedBox(height: 5),
        Text(
          'Build $release',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(
            color: colors.onSurface.withValues(alpha: .75),
            fontSize: 10,
          ),
        ),
      ],
    );
  }
}
