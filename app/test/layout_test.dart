// Walks every screen on phones (including very large system text), tablets and
// desktops, in light and dark mode, and fails on any overflow or layout error.
// SHOTS=1 flutter test --update-goldens test/layout_test.dart also writes
// screenshots to test/goldens/ for a visual check.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:snack_stack/game.dart';
import 'package:snack_stack/main.dart';
import 'package:snack_stack/ui/home.dart' show showAllGamesLink;

const devices = <String, (Size, double, EdgeInsets)>{
  'small320': (Size(320, 568), 1.0, EdgeInsets.only(top: 20)),
  'phone360': (Size(360, 760), 1.0, EdgeInsets.only(top: 24, bottom: 16)),
  'phone360-bigtext': (Size(360, 760), 1.3, EdgeInsets.only(top: 24, bottom: 16)),
  'phone412-hugetext': (Size(412, 915), 1.6, EdgeInsets.only(top: 28, bottom: 16)),
  'phone412-maxtext': (Size(412, 915), 2.0, EdgeInsets.only(top: 28, bottom: 16)),
  'iphone390': (Size(390, 844), 1.0, EdgeInsets.only(top: 47, bottom: 34)),
  'phone-landscape': (Size(844, 390), 1.0, EdgeInsets.only(left: 47, right: 47, bottom: 21)),
  'tablet768': (Size(768, 1024), 1.0, EdgeInsets.only(top: 24)),
  'tablet1024': (Size(1024, 768), 1.0, EdgeInsets.only(top: 24)),
  'laptop1366': (Size(1366, 768), 1.0, EdgeInsets.zero),
  'desktop1920': (Size(1920, 1080), 1.0, EdgeInsets.zero),
};

Future<void> loadFonts() async {
  for (final f in ['Fredoka', 'Nunito']) {
    final l = FontLoader(f)..addFont(Future.value(ByteData.sublistView(File('assets/fonts/$f.ttf').readAsBytesSync())));
    await l.load();
  }
}

void main() {
  final shots = Platform.environment['SHOTS'] == '1';
  setUpAll(loadFonts);
  // The web build shows the "All games" link on the title screen; check its layout too.
  showAllGamesLink = true;

  for (final e in devices.entries) {
    for (final dark in [false, true]) {
      testWidgets('${e.key}${dark ? ' dark' : ''}', (tester) async {
        SharedPreferences.setMockInitialValues({});
        final (size, scale, pad) = e.value;
        tester.view.physicalSize = size * 2;
        tester.view.devicePixelRatio = 2;
        tester.view.padding = FakeViewPadding(
          top: pad.top * 2,
          bottom: pad.bottom * 2,
          left: pad.left * 2,
          right: pad.right * 2,
        );
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        tester.platformDispatcher.platformBrightnessTestValue = dark ? Brightness.dark : Brightness.light;
        addTearDown(() {
          tester.view.reset();
          tester.platformDispatcher.clearAllTestValues();
        });

        late Game g;
        await tester.runAsync(() async {
          g = Game();
          await g.load();
          await g.startLevel(14);
          g.p.level = 17;
          g.p.stars = {'1': 3, '2': 3, '3': 2, '4': 1, '5': 3};
          g.sheet = Sheet.start;
        });
        await tester.pumpWidget(SnackStackApp(g));
        await tester.pump(const Duration(milliseconds: 400));

        Future<void> shot(String name) async {
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 700));
          expect(tester.takeException(), isNull, reason: '${e.key} $name');
          if (shots && (!dark || e.key == 'phone412-hugetext' || e.key == 'phone360')) {
            await expectLater(
              find.byType(SnackStackApp),
              matchesGoldenFile('goldens/${e.key}${dark ? '-dark' : ''}-$name.png'),
            );
          }
        }

        void tapTarget(String text) {
          final box = tester.getSize(find.ancestor(of: find.text(text), matching: find.byType(GestureDetector)).first);
          expect(box.width >= 44 && box.height >= 44, isTrue, reason: '${e.key} "$text" is $box');
        }

        await shot('1-start');
        expect(find.text('All games'), findsOneWidget);
        expect(find.text('Menu'), findsNothing);
        expect(find.bySemanticsLabel('Back to all games on cyborgshadow.com'), findsOneWidget);
        tapTarget('All games');
        g.sheet = Sheet.none;
        g.notifyListeners();
        await shot('2-game');
        expect(find.text('All games'), findsNothing);
        expect(find.bySemanticsLabel('Back to menu'), findsOneWidget);
        tapTarget('Menu');
        // Menu goes back to the title screen and Play picks up the same burrow.
        final before = g.s;
        await tester.tap(find.text('Menu'));
        await tester.pump();
        expect(g.sheet, Sheet.start);
        await tester.pump(const Duration(milliseconds: 400));
        g.p.seenHow = true;
        await tester.ensureVisible(find.text('Play'));
        await tester.pump();
        await tester.tap(find.text('Play'));
        await tester.pump();
        expect(g.sheet, Sheet.none);
        expect(identical(g.s, before), isTrue);
        await tester.pump(const Duration(milliseconds: 400));
        await tester.runAsync(g.hint);
        await shot('3-hint');
        for (final s in [Sheet.drawer, Sheet.how, Sheet.levels, Sheet.stats]) {
          g.open(s);
          await shot('4-${s.name}');
        }
        g.close();
        // solve it with hints for the win screen
        for (var k = 0; k < 40 && !(g.s!.done); k++) {
          await tester.runAsync(g.hint);
          final m = g.hintMove!;
          g.slide(m.p, m.dir);
          await tester.pump(const Duration(milliseconds: 50));
        }
        expect(g.s!.done, isTrue);
        await tester.pump(const Duration(milliseconds: 1500));
        expect(g.sheet, Sheet.win);
        expect(g.winStars, 3);
        await shot('5-win');
        g.dispose();
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 3));
      });
    }
  }
}
