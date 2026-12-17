import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../providers/theme_provider.dart';

const Color _cherryRed = Color(0xFFD84A73);

bool _isCherry(BuildContext context) {
  return context.read<ThemeProvider>().currentTheme == DayloTheme.cherryCrush;
}

Border dayloOutlinedCard(
  BuildContext context, {
  required Color color,
  double width = 1,
}) {
  final cherry = _isCherry(context);

  return Border.all(
    color: cherry ? _cherryRed : color,
    width: cherry && width < 1.4 ? 1.4 : width,
  );
}

Border? dayloCherryBorder(BuildContext context) {
  if (!_isCherry(context)) return null;

  return Border.all(color: _cherryRed, width: 1.4);
}

RoundedRectangleBorder? dayloCherryCardShape(BuildContext context) {
  if (!_isCherry(context)) return null;

  return RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(16),
    side: const BorderSide(color: _cherryRed, width: 1.4),
  );
}
