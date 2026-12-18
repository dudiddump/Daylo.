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
}) async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  final paint = ui.Paint();
  void rect(double x, double y, double w, double h, Color c, {double radius = 0}) {
    paint.color = c;
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(radius)), paint);
  }

  void text(String value, double x, double y, double width, double size, Color color,
      {FontWeight weight = FontWeight.w500, int maxLines = 2}) {
    final painter = TextPainter(
      text: TextSpan(text: value, style: TextStyle(fontSize: size, fontWeight: weight,
        color: color, height: 1.1)),
      textDirection: TextDirection.ltr, maxLines: maxLines, ellipsis: '…',
    )..layout(maxWidth: width);
    painter.paint(canvas, Offset(x, y));
    painter.dispose();
  }

  rect(0, 0, 1080, 1920, colors.surface);
  rect(58, 58, 964, 680, colors.primary, radius: 42);
  text('DAYLO.', 106, 115, 868, 64, colors.onPrimary, weight: FontWeight.w900);
  text('MY OFFLINE ERA', 110, 275, 860, 33, colors.onPrimary);
  text(title, 102, 345, 876, 104, colors.onPrimary, weight: FontWeight.w800);
  text(period, 110, 605, 860, 40, colors.onPrimary);

  void stat(double x, double y, String number, String label) {
    rect(x, y, 468, 334, colors.secondaryContainer, radius: 32);
    text(number, x + 38, y + 40, 392, 105, colors.onSecondaryContainer, weight: FontWeight.w800);
    text(label, x + 38, y + 194, 392, 40, colors.onSecondaryContainer);
  }
  stat(58, 766, '$quests', 'Quests done');
  stat(554, 766, '+$points', 'LorePoints');
  stat(58, 1128, '$shared', 'Shared quests');
  stat(554, 1128, '$types', 'Activity types');
  text('Little wins. Real memories.', 66, 1550, 940, 58, colors.onSurface, weight: FontWeight.w700);
  text('Stop scrolling. Go strolling.', 66, 1775, 940, 34, colors.onSurface);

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
