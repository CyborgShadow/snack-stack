// Snack Stack puzzle engine: board model, solver and level generator.
//
// A board is a W x H burrow with a few fixed pebbles, a sunflower seed on one
// cell, the hamster (a 1x1 piece) and a pile of snacks of different sizes.
// A move slides one piece any distance in one of the four directions, as long
// as every cell it passes over is free. The puzzle is solved when the hamster
// sits on the seed.
//
// Levels are generated from a seed: fill a board at random, explore every
// position reachable from it, then hand the player the position that is
// farthest (in moves) from any solved position. So every level is solvable
// and its par is the true minimum number of moves.
import 'dart:collection';
import 'dart:typed_data';

/// Small, fast seeded random generator (mulberry32), same as Shidoku uses.
double Function() mulberry(int seed) {
  var a = seed & 0xFFFFFFFF;
  return () {
    a = (a + 0x6D2B79F5) & 0xFFFFFFFF;
    var t = a;
    t = _imul(t ^ (t >>> 15), t | 1);
    t ^= (t + _imul(t ^ (t >>> 7), t | 61)) & 0xFFFFFFFF;
    return ((t ^ (t >>> 14)) & 0xFFFFFFFF) / 4294967296;
  };
}

int _imul(int a, int b) {
  final ah = (a >>> 16) & 0xFFFF, al = a & 0xFFFF, bh = (b >>> 16) & 0xFFFF, bl = b & 0xFFFF;
  return ((al * bl) + ((((ah * bl) + (al * bh)) << 16) & 0xFFFFFFFF)) & 0xFFFFFFFF;
}

/// Piece sizes. Index 0 of a puzzle's pieces is always the hamster (1x1).
class Shape {
  final int w, h;
  const Shape(this.w, this.h);
  int get cls => w * 8 + h;
  @override
  String toString() => '${w}x$h';
}

/// One move: piece [p] slides [d] cells in direction [dir] (0 up, 1 right, 2 down, 3 left).
class Move {
  final int p, dir, d;
  const Move(this.p, this.dir, this.d);
  @override
  bool operator ==(Object other) => other is Move && other.p == p && other.dir == dir && other.d == d;
  @override
  int get hashCode => p * 1000 + dir * 100 + d;
  @override
  String toString() => 'p$p ${'URDL'[dir]}$d';
}

const dxs = [0, 1, 0, -1], dys = [-1, 0, 1, 0];

class Puzzle {
  final int w, h;

  /// Cells that never move (pebbles).
  final List<bool> rock;
  final int seedCell;
  final List<Shape> shapes;

  /// Top-left cell of each piece at the start.
  final Uint8List start;

  /// Minimum number of moves to solve from [start].
  final int par;

  /// Size of the reachable state space, a rough "how lost can you get" measure.
  final int states;

  /// One shortest solution from [start].
  final List<Move> solution;

  Puzzle(
    this.w,
    this.h,
    this.rock,
    this.seedCell,
    this.shapes,
    this.start,
    this.par,
    this.states, [
    this.solution = const [],
  ]);

  // Piece indexes grouped by size (hamster alone first), for state keys.
  late final List<List<int>> _groups = () {
    final m = <int, List<int>>{};
    for (var i = 1; i < shapes.length; i++) {
      (m[shapes[i].cls] ??= []).add(i);
    }
    final ks = m.keys.toList()..sort();
    return [
      [0],
      for (final k in ks) m[k]!,
    ];
  }();
  late final List<int> _keyBuf = List<int>.filled(shapes.length, 0);

  bool solved(Uint8List pos) => pos[0] == seedCell;

  Map<String, dynamic> toJson() => {
    'w': w,
    'h': h,
    'rock': [
      for (var i = 0; i < rock.length; i++)
        if (rock[i]) i,
    ],
    'seed': seedCell,
    'shapes': [for (final s in shapes) s.w * 10 + s.h],
    'start': start.toList(),
    'par': par,
    'states': states,
    'sol': [
      for (final m in solution) [m.p, m.dir, m.d],
    ],
  };

  static Puzzle? fromJson(dynamic j) {
    try {
      if (j is! Map) return null;
      int i(String k) => (j[k] as num).toInt();
      List<int> ints(dynamic v) => (v as List).map((e) => (e as num).toInt()).toList();
      final w = i('w'), h = i('h');
      final rocks = ints(j['rock']);
      return Puzzle(
        w,
        h,
        [for (var c = 0; c < w * h; c++) rocks.contains(c)],
        i('seed'),
        [for (final s in ints(j['shapes'])) Shape(s ~/ 10, s % 10)],
        Uint8List.fromList(ints(j['start'])),
        i('par'),
        i('states'),
        [for (final m in (j['sol'] as List)) Move(ints(m)[0], ints(m)[1], ints(m)[2])],
      );
    } catch (_) {
      return null;
    }
  }

  /// Occupancy: -2 rock, -1 empty, else piece index.
  Int16List grid(Uint8List pos) {
    final g = Int16List(w * h)..fillRange(0, w * h, -1);
    for (var i = 0; i < w * h; i++) {
      if (rock[i]) g[i] = -2;
    }
    for (var p = 0; p < shapes.length; p++) {
      final x0 = pos[p] % w, y0 = pos[p] ~/ w, s = shapes[p];
      for (var y = y0; y < y0 + s.h; y++) {
        for (var x = x0; x < x0 + s.w; x++) {
          g[y * w + x] = p;
        }
      }
    }
    return g;
  }

  /// How far piece [p] can slide in [dir].
  int reach(Int16List g, Uint8List pos, int p, int dir) {
    final s = shapes[p];
    var x0 = pos[p] % w, y0 = pos[p] ~/ w;
    var d = 0;
    while (true) {
      // the edge row/column the piece is moving into
      final nx = x0 + dxs[dir], ny = y0 + dys[dir];
      if (nx < 0 || ny < 0 || nx + s.w > w || ny + s.h > h) return d;
      if (dir == 0 || dir == 2) {
        final yy = dir == 0 ? ny : ny + s.h - 1;
        for (var x = nx; x < nx + s.w; x++) {
          if (g[yy * w + x] != -1 && g[yy * w + x] != p) return d;
        }
      } else {
        final xx = dir == 3 ? nx : nx + s.w - 1;
        for (var y = ny; y < ny + s.h; y++) {
          if (g[y * w + xx] != -1 && g[y * w + xx] != p) return d;
        }
      }
      x0 = nx;
      y0 = ny;
      d++;
    }
  }

  void forEachMove(Uint8List pos, void Function(Move m) f) {
    final g = grid(pos);
    for (var p = 0; p < shapes.length; p++) {
      for (var dir = 0; dir < 4; dir++) {
        final r = reach(g, pos, p, dir);
        if (r > 0) f(Move(p, dir, r));
      }
    }
  }

  Uint8List apply(Uint8List pos, Move m) {
    final n = Uint8List.fromList(pos);
    n[m.p] = pos[m.p] + (dys[m.dir] * w + dxs[m.dir]) * m.d;
    return n;
  }

  /// Same-size snacks are interchangeable, so positions that only swap them are the same state.
  String key(Uint8List pos) {
    final b = _keyBuf;
    var o = 0;
    for (final g in _groups) {
      final start = o;
      for (final i in g) {
        // insertion sort inside the group
        final v = pos[i];
        var j = o++;
        while (j > start && b[j - 1] > v) {
          b[j] = b[j - 1];
          j--;
        }
        b[j] = v;
      }
    }
    return String.fromCharCodes(b);
  }

  /// Shortest solution from [pos] (empty if already solved, null if none within [cap] states).
  List<Move>? solve(Uint8List pos, {int cap = 400000}) => search(pos, cap: cap)?.$1;

  /// Breadth-first search: the shortest solution and how many states it looked at.
  (List<Move>, int)? search(Uint8List pos, {int cap = 400000}) {
    if (solved(pos)) return (const <Move>[], 1);
    final states = <Uint8List>[pos];
    final parent = <int>[-1];
    final via = <Move?>[null];
    final seen = HashSet<String>()..add(key(pos));
    for (var i = 0; i < states.length; i++) {
      final cur = states[i];
      List<Move>? found;
      forEachMove(cur, (m) {
        if (found != null) return;
        final n = apply(cur, m);
        if (!seen.add(key(n))) return;
        states.add(n);
        parent.add(i);
        via.add(m);
        if (solved(n)) {
          final path = <Move>[];
          for (var k = states.length - 1; k > 0; k = parent[k]) {
            path.add(via[k]!);
          }
          found = path.reversed.toList();
        }
      });
      if (found != null) return (found!, states.length);
      if (states.length > cap) return null;
    }
    return null;
  }
}

/// What a level asks for.
class Recipe {
  final int w, h, empties, rocks, minPar, maxPar;

  /// How often each snack size is picked while filling the burrow.
  final Map<Shape, int> weights;
  const Recipe(this.w, this.h, this.empties, this.rocks, this.minPar, this.maxPar, this.weights);
}

const s11 = Shape(1, 1), s21 = Shape(2, 1), s12 = Shape(1, 2), s31 = Shape(3, 1), s13 = Shape(1, 3), s22 = Shape(2, 2);

/// The recipe for campaign level [level] (1-based). Difficulty ramps up, then
/// cycles so a hard level is followed by a breather.
Recipe recipeFor(int level) {
  const light = {s22: 1, s21: 3, s12: 3, s31: 1, s13: 1, s11: 3};
  const chunky = {s22: 2, s21: 3, s12: 3, s31: 1, s13: 1, s11: 2};
  if (level <= 1) return const Recipe(5, 5, 8, 2, 2, 2, light);
  if (level <= 3) return const Recipe(5, 5, 7, 2, 3, 4, light);
  if (level <= 10) return Recipe(5, 5, 6, 2, 4 + (level - 4) ~/ 3, 6 + (level - 4) ~/ 3, light);
  final c = level % 3; // 1 breather, 2 normal, 0 hard
  if (level <= 25) {
    return Recipe(6, 6, 6, 3, [7, 6, 8][c], [10, 8, 11][c], light);
  }
  if (level <= 45) {
    return Recipe(6, 6, 5, 3, [10, 7, 9][c], [14, 9, 12][c], chunky);
  }
  return Recipe(7, 7, 6, 4, [11, 8, 10][c], [16, 10, 13][c], chunky);
}

/// The daily snack: a medium 6x6 board everyone gets on the same day.
const dailyRecipe = Recipe(6, 6, 5, 3, 8, 11, {s22: 2, s21: 3, s12: 3, s31: 1, s13: 1, s11: 2});

int levelSeed(int level) => 2000 + level * 7919;

String difficultyOf(int par) => par <= 4
    ? 'Easy'
    : par <= 8
    ? 'Medium'
    : par <= 12
    ? 'Hard'
    : 'Tricky';

/// Stars for finishing in [moves]: 3 at par, 2 within half again, else 1.
int starsFor(int moves, int par) => moves <= par
    ? 3
    : moves <= par + (par + 1) ~/ 2
    ? 2
    : 1;

/// Builds a puzzle from [seed]. Tries random fills until one has a par in range,
/// keeping the closest one if none does.
Puzzle generate(int seed, Recipe r, {int attempts = 400, int cap = 12000}) {
  final g = _Gen(seed, r);
  for (var a = 0; a < attempts && !g.step(cap); a++) {}
  return g.result;
}

/// Same as [generate], but gives the UI a chance to draw between attempts.
Future<Puzzle> generateAsync(int seed, Recipe r, {int attempts = 400, int cap = 12000}) async {
  final g = _Gen(seed, r);
  final sw = Stopwatch()..start();
  for (var a = 0; a < attempts && !g.step(cap); a++) {
    if (sw.elapsedMilliseconds > 12) {
      await Future<void>.delayed(Duration.zero);
      sw.reset();
    }
  }
  return g.result;
}

class _Gen {
  final Recipe r;
  final double Function() rnd;
  Puzzle? best;
  var bestScore = -1000000; // (not -1 << 30: on the web that is a large positive number)
  _Gen(int seed, this.r) : rnd = mulberry(seed);

  /// One attempt; true when a puzzle in range was found.
  bool step(int cap) {
    final p = _attempt(rnd, r, cap);
    if (p == null) return false;
    final score = p.par > r.maxPar ? r.maxPar - p.par : p.par;
    if (score > bestScore) {
      best = p;
      bestScore = score;
    }
    return p.par >= r.minPar && p.par <= r.maxPar;
  }

  Puzzle get result => best ?? _fallback(r);
}

Puzzle? _attempt(double Function() rnd, Recipe r, int cap) {
  final w = r.w, h = r.h, n = w * h;
  int ri(int k) => (rnd() * k).floor();
  final rock = List<bool>.filled(n, false);
  final occ = List<bool>.filled(n, false);
  // pebbles away from the very edges look nicer and make better puzzles
  for (var k = 0; k < r.rocks; k++) {
    for (var t = 0; t < 20; t++) {
      final c = ri(n);
      if (!rock[c]) {
        rock[c] = true;
        occ[c] = true;
        break;
      }
    }
  }
  final seedCandidates = [
    for (var c = 0; c < n; c++)
      if (!rock[c]) c,
  ];
  final seedCell = seedCandidates[ri(seedCandidates.length)];

  bool fits(Shape s, int x, int y) {
    if (x + s.w > w || y + s.h > h) return false;
    for (var yy = y; yy < y + s.h; yy++) {
      for (var xx = x; xx < x + s.w; xx++) {
        if (occ[yy * w + xx]) return false;
      }
    }
    return true;
  }

  void mark(Shape s, int x, int y) {
    for (var yy = y; yy < y + s.h; yy++) {
      for (var xx = x; xx < x + s.w; xx++) {
        occ[yy * w + xx] = true;
      }
    }
  }

  // Start solved: the hamster on the seed, then the snacks around it.
  final shapes = <Shape>[s11];
  final pos = <int>[seedCell];
  occ[seedCell] = true;
  final bag = <Shape>[
    for (final e in r.weights.entries)
      for (var k = 0; k < e.value; k++) e.key,
  ];
  var free = occ.where((o) => !o).length;
  var misses = 0;
  while (free > r.empties && misses < 30) {
    final sh = bag[ri(bag.length)];
    final spots = <int>[];
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        if (fits(sh, x, y)) spots.add(y * w + x);
      }
    }
    if (spots.isEmpty || free - sh.w * sh.h < r.empties - 1) {
      misses++;
      continue;
    }
    final c = spots[ri(spots.length)];
    mark(sh, c % w, c ~/ w);
    shapes.add(sh);
    pos.add(c);
    free -= sh.w * sh.h;
  }
  if (free < 2) return null;

  // Move the hamster off the seed to a random free cell.
  final freeCells = [
    for (var c = 0; c < n; c++)
      if (!occ[c]) c,
  ];
  pos[0] = freeCells[ri(freeCells.length)];
  final pz = Puzzle(w, h, rock, seedCell, shapes, Uint8List.fromList(pos), 0, 0);
  final res = pz.search(pz.start, cap: cap);
  if (res == null) return null;
  // A level where the hamster can just zoom to the seed is no puzzle.
  final snackMoves = res.$1.where((m) => m.p != 0).length;
  if (res.$1.length >= 2 && snackMoves == 0) return null;
  return Puzzle(w, h, rock, seedCell, shapes, pz.start, res.$1.length, res.$2, res.$1);
}

Puzzle _fallback(Recipe r) {
  // Practically never used: a tiny hand-made level.
  final rock = List<bool>.filled(r.w * r.h, false);
  return Puzzle(r.w, r.h, rock, r.w - 1, const [s11], Uint8List.fromList([0]), 1, 2, [Move(0, 1, r.w - 1)]);
}
