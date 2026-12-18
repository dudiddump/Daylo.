import 'dart:ui' as ui;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:daylo/screens/recap/recap_image.dart';

void main() {
  testWidgets('recap exports a 1080 by 1920 PNG', (tester) async {
    await tester.runAsync(() async {
      final bytes = await renderRecapImage(
        colors: const ColorScheme.light(), title: 'DayRecap', period: 'Dec 18',
        quests: 3, points: 30, shared: 1, types: 2,
      );
      final codec = await ui.instantiateImageCodec(bytes);
      try {
        final frame = await codec.getNextFrame();
        expect(frame.image.width, 1080);
        expect(frame.image.height, 1920);
        frame.image.dispose();
      } finally {
        codec.dispose();
      }
    });
  });
}
