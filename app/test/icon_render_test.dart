// Renders the app icon art to assets/icon/ (run: ICONS=1 flutter test --update-goldens test/icon_render_test.dart).
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snack_stack/art.dart';

Widget icon(double scale, {bool round = false}) => Container(
  width: 1024,
  height: 1024,
  decoration: const BoxDecoration(gradient: RadialGradient(colors: [Color(0xFFB4F0DC), Color(0xFF7ED9BF)], radius: .8)),
  child: Center(
    child: SizedBox(
      width: 1024 * scale,
      height: 1024 * scale,
      child: Stack(
        children: [
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            bottom: 1024 * scale * .06,
            child: Hamster(size: 1024 * scale, mood: Mood.happy),
          ),
          Positioned(
            right: 1024 * scale * .0,
            bottom: 0,
            width: 1024 * scale * .34,
            height: 1024 * scale * .34,
            child: Svg(seedSvg, width: 1024 * scale * .34, height: 1024 * scale * .34),
          ),
        ],
      ),
    ),
  ),
);

void main() {
  if (Platform.environment['ICONS'] != '1') return;
  for (final (name, scale) in [('icon', .84), ('foreground', .58)]) {
    testWidgets(name, (tester) async {
      tester.view.physicalSize = const Size(1024, 1024);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: RepaintBoundary(child: icon(scale)),
        ),
      );
      await tester.pump();
      await expectLater(find.byType(RepaintBoundary).first, matchesGoldenFile('../assets/icon/$name.png'));
    });
  }
}
