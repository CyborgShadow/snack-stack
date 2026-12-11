import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:snack_stack/engine.dart';

void main() {
  test('levels are solvable, par is the true minimum, and generation is repeatable', () {
    for (var l = 1; l <= 40; l++) {
      final r = recipeFor(l);
      final pz = generate(levelSeed(l), r);
      expect(pz.par, inInclusiveRange(r.minPar, r.maxPar), reason: 'level $l par');
      expect(pz.solved(pz.start), isFalse, reason: 'level $l starts solved');
      // the stored solution works
      var pos = Uint8List.fromList(pz.start);
      for (final m in pz.solution) {
        final g = pz.grid(pos);
        expect(pz.reach(g, pos, m.p, m.dir), m.d, reason: 'level $l: every move slides all the way');
        pos = pz.apply(pos, m);
      }
      expect(pz.solved(pos), isTrue, reason: 'level $l solution');
      expect(pz.solution.length, pz.par);
      // an independent, uncapped search agrees on par
      expect(pz.solve(pz.start, cap: 1 << 30)!.length, pz.par, reason: 'level $l optimal');
      // same seed, same level
      final again = generate(levelSeed(l), r);
      expect(again.start, pz.start);
      expect(again.seedCell, pz.seedCell);
    }
  });

  test('daily recipe and save format round-trip', () {
    final pz = generate(20261211 * 31 + 7, dailyRecipe);
    final back = Puzzle.fromJson(pz.toJson())!;
    expect(back.start, pz.start);
    expect(back.par, pz.par);
    expect(back.solution, pz.solution);
    expect([for (final s in back.shapes) s.cls], [for (final s in pz.shapes) s.cls]);
  });

  // Phones, desktop and the web must build the exact same levels. CI also runs this
  // file with --platform chrome, where integers behave differently.
  test('levels 1-30 match the reference on every platform', () {
    final got = [
      for (var l = 1; l <= 30; l++)
        () {
          final p = generate(levelSeed(l), recipeFor(l));
          return '${p.par}:${p.start.take(3).join('.')}';
        }(),
    ].join(' ');
    expect(
      got,
      '2:16.8.21 4:2.10.0 3:24.1.19 6:8.9.5 6:4.20.18 5:18.23.0 5:23.8.6 7:3.16.19 7:20.16.7 7:24.18.6 8:11.19.3 8:0.4.1 6:2.27.12 10:26.19.2 10:17.7.19 7:23.24.33 8:12.11.9 10:3.18.2 7:14.16.9 8:25.20.30 8:24.27.0 7:4.22.23 9:33.27.1 10:26.34.9 6:17.24.12 9:20.1.0 11:10.8.33 8:12.4.18 10:22.20.16 11:26.12.31',
    );
  });

  test('stars', () {
    expect(starsFor(6, 6), 3);
    expect(starsFor(9, 6), 2);
    expect(starsFor(10, 6), 1);
  });
}
