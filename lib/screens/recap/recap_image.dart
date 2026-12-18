import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:material_ui/material_ui.dart';

Future<Uint8List> renderRecapImage({
  required ColorScheme colors,
  required String title,
  required String period,
  required int quests,
  required int points,
  required int shared,
  required int types,
  TextStyle? displayStyle,
  TextStyle? bodyStyle,
}) async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  final paint = ui.Paint();
  final ink = colors.onSurface;
  final paper = colors.surface;
  final dark = colors.brightness == Brightness.dark;
  final accent = colors.primary;
  final panel = dark ? colors.secondaryContainer : colors.primary;
  final panelInk = dark ? colors.onSecondaryContainer : colors.onPrimary;

  void rect(double x, double y, double w, double h, Color color, {double radius = 0}) {
    paint.color = color;
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(radius)), paint);
  }

  void text(String value, double x, double y, double width, double size, Color color,
      {bool display = false, int maxLines = 1, double tracking = 0}) {
    final base = (display ? displayStyle : bodyStyle) ??
        TextStyle(fontWeight: display ? FontWeight.w800 : FontWeight.w500);
    final painter = TextPainter(
      text: TextSpan(text: value, style: base.copyWith(
        fontSize: size, color: color, height: 1.05, letterSpacing: tracking,
      )),
      textDirection: TextDirection.ltr, maxLines: maxLines, ellipsis: '…',
    )..layout(maxWidth: width);
    painter.paint(canvas, Offset(x, y));
    painter.dispose();
  }

  // A story-sized editorial layout with a single hero number.
  rect(0, 0, 1080, 1920, paper);
  text('DAYLO.', 88, 140, 550, 66, ink, display: true, tracking: -4);
  rect(812, 153, 180, 54, accent, radius: 27);
  text('OFFLINE', 833, 167, 144, 22, colors.onPrimary, tracking: 2);
  text(period.toUpperCase(), 90, 280, 900, 32, ink, maxLines: 2, tracking: 2);
  final weekly = title.toLowerCase().contains('week');
  text(weekly ? 'week in' : 'day in', 80, 380, 920, 125, ink, display: true, tracking: -7);
  text('real life.', 80, 514, 920, 125, ink, display: true, tracking: -7);
  rect(88, 695, 904, 590, panel, radius: 44);
  // A simple sunburst adds a distinctive visual without obscuring stats.
  final center = Offset(861, 824);
  paint.color = panelInk.withValues(alpha: .72);
  paint.strokeWidth = 5;
  paint.strokeCap = ui.StrokeCap.round;
  for (final delta in [const Offset(0, 38), const Offset(38, 0),
    const Offset(27, 27), const Offset(27, -27)]) {
    canvas.drawLine(center - delta, center + delta, paint);
  }
  text('$quests', 124, 745, 680, quests.toString().length > 3 ? (780 / quests.toString().length).clamp(48.0, 270.0).toDouble() : 270, panelInk, display: true, tracking: -8);
  text(quests == 1 ? 'quest made canon' : 'quests made canon', 135, 1065, 795, 48, panelInk, display: true);
  text('+$points LorePoints', 138, 1150, 790, 37, panelInk);
  rect(88, 1340, 904, 3, ink.withValues(alpha: .22));
  text('$shared', 92, 1390, 420, 90, ink, display: true, tracking: -3);
  text('Shared quests', 96, 1495, 410, 32, ink);
  rect(536, 1385, 3, 164, ink.withValues(alpha: .20));
  text('$types', 580, 1390, 410, 90, ink, display: true, tracking: -3);
  text('Activity types', 584, 1495, 410, 32, ink);
  rect(88, 1592, 904, 3, ink.withValues(alpha: .22));
  text('Stop scrolling. Go strolling.', 90, 1690, 900, 37, ink, display: true, maxLines: 2);

  final picture = recorder.endRecording();
  try {
    final image = await picture.toImage(1080, 1920);
    try {
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      if (bytes == null) throw StateError('Could not create recap image.');
      return bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes);
    } finally {
      image.dispose();
    }
  } finally {
    picture.dispose();
  }
}
