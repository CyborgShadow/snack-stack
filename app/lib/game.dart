// Game state, rules and saving. Everything is kept on the device only
// (localStorage on the web, app preferences elsewhere) under "snackstack.v1".
import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'art.dart' show Mood;
import 'audio/sound.dart';
import 'engine.dart';
import 'platform/platform.dart';

String dayKey(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
int daySeed(DateTime d) => (d.year * 10000 + d.month * 100 + d.day) * 31 + 7;

const _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];
const _days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
String dayLabel(DateTime d) => '${_days[d.weekday - 1]}, ${_months[d.month - 1]} ${d.day}';

class Options {
  bool music = true, sfx = true, haptics = true;
  Map<String, dynamic> toJson() => {'music': music, 'sfx': sfx, 'haptics': haptics};
  void read(dynamic j) {
    if (j is! Map) return;
    music = j['music'] as bool? ?? music;
    sfx = j['sfx'] as bool? ?? sfx;
    haptics = j['haptics'] as bool? ?? haptics;
  }
}

class Progress {
  /// Highest level unlocked.
  int level = 1;
  int wins = 0, moves = 0, streak = 0, bestStreak = 0, threeStars = 0;
  String lastDaily = '';
  bool seenHow = false;
  Map<String, int> stars = {}, best = {}, daily = {};

  int starsOf(int level) => stars['$level'] ?? 0;
  int get totalStars => stars.values.fold(0, (a, b) => a + b);

  Map<String, dynamic> toJson() => {
    'level': level,
    'wins': wins,
    'moves': moves,
    'streak': streak,
    'bestStreak': bestStreak,
    'lastDaily': lastDaily,
    'seenHow': seenHow,
    'stars': stars,
    'best': best,
    'daily': daily,
  };
  void read(dynamic j) {
    if (j is! Map) return;
    Map<String, int> m(dynamic v) =>
        v is Map ? v.map((k, x) => MapEntry(k.toString(), (x as num).floor())) : <String, int>{};
    int i(String k, int d) => (j[k] as num? ?? d).toInt();
    level = math.max(1, i('level', 1));
    wins = i('wins', 0);
    moves = i('moves', 0);
    streak = i('streak', 0);
    bestStreak = i('bestStreak', 0);
    lastDaily = j['lastDaily'] as String? ?? '';
    seenHow = j['seenHow'] as bool? ?? false;
    stars = m(j['stars']);
    best = m(j['best']);
    daily = m(j['daily']);
  }
}

enum Sheet { none, start, drawer, how, levels, stats, win }

/// The puzzle being played.
class Play {
  final String kind; // level or daily
  final int? level;
  final String? day;
  final Puzzle pz;
  Uint8List pos;
  final List<Move> history;
  bool done;
  Play(this.kind, this.pz, {this.level, this.day, Uint8List? pos, List<Move>? history, this.done = false})
    : pos = pos ?? Uint8List.fromList(pz.start),
      history = history ?? [];

  int get moves => history.length;

  Map<String, dynamic> toJson() => {
    'kind': kind,
    if (level != null) 'L': level,
    if (day != null) 'day': day,
    'pz': pz.toJson(),
    'hist': [
      for (final m in history) [m.p, m.dir, m.d],
    ],
    'done': done,
  };

  static Play? fromJson(dynamic j) {
    try {
      if (j is! Map) return null;
      final pz = Puzzle.fromJson(j['pz']);
      if (pz == null) return null;
      final p = Play(
        j['kind'] as String? ?? 'level',
        pz,
        level: (j['L'] as num?)?.toInt(),
        day: j['day'] as String?,
        done: j['done'] == true,
      );
      for (final m in (j['hist'] as List? ?? [])) {
        final l = (m as List).map((e) => (e as num).toInt()).toList();
        final mv = Move(l[0], l[1], l[2]);
        p.history.add(mv);
        p.pos = pz.apply(p.pos, mv);
      }
      return p;
    } catch (_) {
      return null;
    }
  }
}

/// A slide the board should animate (and the bump at its end).
class SlideFx {
  final int piece, dir, id;
  final bool blocked;
  SlideFx(this.piece, this.dir, this.id, {this.blocked = false});
}

const _cheers = ['Zoom!', 'Nice push.', 'Out of the way, snack!', 'Ooh, getting closer.', 'Peanut approves.', 'Tidy!'];

class Game extends ChangeNotifier {
  Play? s;
  final o = Options();
  var p = Progress();
  final sound = Sound();
  Sheet sheet = Sheet.start;
  String msg = 'Swipe a snack. It slides until it bumps into something.';
  Mood mood = Mood.idle;
  int moodPulse = 0;
  bool loading = false;
  int selected = 0;
  SlideFx? fx;
  int _fxId = 0;

  /// The hinted move, shown as an arrow on the board.
  Move? hintMove;

  /// Win screen details.
  int winStars = 0;
  bool winRecord = false;
  String winNote = '';

  final Map<int, Future<Puzzle>> _levelCache = {};
  final _rnd = math.Random();

  int get levelCap => p.level;

  Future<void> load() async {
    dynamic d;
    try {
      final raw = await loadSave();
      if (raw != null) d = jsonDecode(raw);
    } catch (_) {}
    if (d is Map) {
      o.read(d['O']);
      p.read(d['P']);
      s = Play.fromJson(d['S']);
    }
    sound.music = o.music;
    sound.sfx = o.sfx;
    hapticsOn = o.haptics;
    if (s != null) {
      msg = s!.done ? 'Seed found! Tap Next for another level.' : 'Welcome back. Your burrow is just how you left it.';
    } else {
      await startLevel(p.level, quiet: true);
    }
  }

  void save() {
    try {
      writeSave(jsonEncode({'S': s?.toJson(), 'O': o.toJson(), 'P': p.toJson()}));
    } catch (_) {}
  }

  // ---------- starting puzzles ----------

  Future<Puzzle> _levelPuzzle(int level) => _levelCache[level] ??= generateAsync(levelSeed(level), recipeFor(level));

  /// Start campaign level [level].
  Future<void> startLevel(int level, {bool quiet = false}) async {
    loading = true;
    hintMove = null;
    if (!quiet) notifyListeners();
    final pz = await _levelPuzzle(level);
    s = Play('level', pz, level: level);
    loading = false;
    selected = 0;
    mood = Mood.idle;
    msg = level == 1
        ? 'Swipe a snack. It slides until it bumps into something. Get Peanut to the seed!'
        : 'Level $level. Best path: ${pz.par} moves.';
    save();
    notifyListeners();
    // get the next one ready while this one is played
    Future<void>.delayed(const Duration(milliseconds: 600), () => _levelPuzzle(level + 1));
  }

  Future<void> startDaily() async {
    final now = DateTime.now();
    final key = dayKey(now);
    if (s?.kind == 'daily' && s?.day == key) {
      close();
      return;
    }
    loading = true;
    hintMove = null;
    close();
    final pz = await generateAsync(daySeed(now), dailyRecipe);
    s = Play('daily', pz, day: key);
    loading = false;
    selected = 0;
    mood = Mood.idle;
    msg = p.daily.containsKey(key)
        ? 'You already found today\'s seed. Play again for fun!'
        : 'Daily snack for ${dayLabel(now)}. Best path: ${pz.par} moves.';
    save();
    notifyListeners();
  }

  String get modeLabel {
    final c = s;
    if (c == null) return '';
    return c.kind == 'daily' ? 'Daily snack' : 'Level ${c.level}';
  }

  // ---------- playing ----------

  /// Swipe piece [piece] toward [dir]. Returns true if it moved.
  bool slide(int piece, int dir) {
    final c = s;
    if (c == null || c.done || loading || sheet != Sheet.none) return false;
    selected = piece;
    final g = c.pz.grid(c.pos);
    final r = c.pz.reach(g, c.pos, piece, dir);
    if (r == 0) {
      sound.play('nope');
      buzz('tap');
      fx = SlideFx(piece, dir, ++_fxId, blocked: true);
      notifyListeners();
      return false;
    }
    final m = Move(piece, dir, r);
    final wasHint = hintMove == m;
    c.history.add(m);
    c.pos = c.pz.apply(c.pos, m);
    p.moves++;
    hintMove = null;
    fx = SlideFx(piece, dir, ++_fxId);
    sound.play(piece == 0 ? 'squeak' : 'slide', r - 1);
    Future<void>.delayed(Duration(milliseconds: slideMs(r) - 20), () {
      sound.play('bump');
      buzz('bump');
    });
    if (c.pz.solved(c.pos)) {
      _win();
    } else {
      final left = c.moves;
      if (wasHint) {
        msg = 'That\'s the one!';
      } else if (piece == 0 && left == 1) {
        msg = 'Peanut zooms until something gets in the way.';
      } else if (_rnd.nextDouble() < .25) {
        msg = _cheers[_rnd.nextInt(_cheers.length)];
      }
      mood = piece == 0 ? Mood.happy : Mood.idle;
      moodPulse++;
    }
    save();
    notifyListeners();
    return true;
  }

  static int slideMs(int cells) => 90 + cells * 55;

  void select(int piece) {
    if (s == null || s!.done) return;
    selected = piece;
    sound.play('click');
    notifyListeners();
  }

  void undo() {
    final c = s;
    if (c == null || c.done || c.history.isEmpty) return;
    c.history.removeLast();
    c.pos = Uint8List.fromList(c.pz.start);
    for (final m in c.history) {
      c.pos = c.pz.apply(c.pos, m);
    }
    hintMove = null;
    fx = null;
    sound.play('undo');
    msg = 'Undone.';
    mood = Mood.idle;
    save();
    notifyListeners();
  }

  void restart() {
    final c = s;
    if (c == null) return;
    s = Play(c.kind, c.pz, level: c.level, day: c.day);
    hintMove = null;
    fx = null;
    selected = 0;
    sound.play('undo');
    msg = 'Fresh start. Best path: ${c.pz.par} moves.';
    mood = Mood.idle;
    close();
    save();
    notifyListeners();
  }

  /// Point at the next move of a shortest solution from here.
  Future<void> hint() async {
    final c = s;
    if (c == null || c.done || loading) return;
    Move? next;
    // On the original path? Use the stored solution.
    final atStart = c.pz.key(c.pz.start);
    var pos = Uint8List.fromList(c.pz.start);
    final sol = c.pz.solution;
    var idx = -1;
    if (c.pz.key(c.pos) == atStart) idx = 0;
    for (var k = 0; k < sol.length && idx < 0; k++) {
      pos = c.pz.apply(pos, sol[k]);
      if (c.pz.key(pos) == c.pz.key(c.pos)) idx = k + 1;
    }
    if (idx >= 0 && idx < sol.length) {
      next = _matchPiece(c, sol[idx]);
    } else {
      msg = 'Peanut is thinking...';
      notifyListeners();
      await Future<void>.delayed(const Duration(milliseconds: 30));
      final path = c.pz.solve(c.pos, cap: 60000);
      if (path == null || path.isEmpty) {
        mood = Mood.worried;
        moodPulse++;
        msg = 'Hmm, no way to the seed from here. Undo a few moves or restart.';
        sound.play('stuck');
        buzz('wrong');
        notifyListeners();
        return;
      }
      next = path.first;
    }
    hintMove = next;
    selected = next.p;
    mood = Mood.happy;
    moodPulse++;
    msg = next.p == 0
        ? 'Try sending Peanut ${_dirName[next.dir]}.'
        : 'Try sliding the glowing snack ${_dirName[next.dir]}.';
    sound.play('hint');
    notifyListeners();
  }

  static const _dirName = ['up', 'right', 'down', 'left'];

  /// The stored solution names pieces by their original index; same-size snacks may
  /// have swapped places since, so find the piece actually sitting at that spot.
  Move _matchPiece(Play c, Move m) {
    final from = Uint8List.fromList(c.pz.start);
    var pos = from;
    for (final mv in c.pz.solution) {
      if (identical(mv, m)) break;
      pos = c.pz.apply(pos, mv);
    }
    final cell = pos[m.p];
    for (var i = 0; i < c.pos.length; i++) {
      if (c.pos[i] == cell && c.pz.shapes[i].cls == c.pz.shapes[m.p].cls && (i == 0) == (m.p == 0)) {
        return Move(i, m.dir, m.d);
      }
    }
    return m;
  }

  void _win() {
    final c = s!;
    c.done = true;
    hintMove = null;
    mood = Mood.munch;
    moodPulse++;
    winStars = starsFor(c.moves, c.pz.par);
    winRecord = false;
    p.wins++;
    if (winStars == 3) p.threeStars++;
    if (c.kind == 'level') {
      final l = c.level!;
      final k = '$l';
      final prevBest = p.best[k];
      if (prevBest == null || c.moves < prevBest) {
        winRecord = prevBest != null;
        p.best[k] = c.moves;
      }
      if (winStars > p.starsOf(l)) p.stars[k] = winStars;
      if (l >= p.level) p.level = l + 1;
    } else {
      final k = c.day!;
      final first = !p.daily.containsKey(k);
      if (first || c.moves < p.daily[k]!) p.daily[k] = c.moves;
      if (first) {
        final y = dayKey(DateTime.now().subtract(const Duration(days: 1)));
        p.streak = p.lastDaily == y ? p.streak + 1 : 1;
        p.lastDaily = k;
        p.bestStreak = math.max(p.bestStreak, p.streak);
      }
    }
    winNote = c.moves <= c.pz.par
        ? 'Perfect! ${c.moves} moves, the best possible.'
        : '${c.moves} moves. The best path takes ${c.pz.par}.';
    msg = 'Nom nom nom! Seed found.';
    Future<void>.delayed(const Duration(milliseconds: 260), () {
      sound.play('win');
      buzz('win');
    });
    Future<void>.delayed(const Duration(milliseconds: 1100), () {
      if (s == c && c.done && sheet == Sheet.none) {
        sheet = Sheet.win;
        notifyListeners();
      }
    });
  }

  Future<void> next() async {
    final c = s;
    close();
    if (c == null || c.kind == 'daily') {
      await startLevel(p.level);
    } else {
      await startLevel(c.level! + 1);
    }
    sound.play('level');
  }

  // ---------- sheets, options, sound ----------

  void open(Sheet sh) {
    sheet = sh;
    if (sh == Sheet.how) {
      p.seenHow = true;
      save();
    }
    notifyListeners();
  }

  void close() {
    sheet = Sheet.none;
    notifyListeners();
  }

  void click() => sound.play('click');

  /// Back to the title screen. The current burrow stays as it is, so Play picks it up again.
  void goHome() {
    sheet = Sheet.start;
    save();
    notifyListeners();
  }

  /// The title screen's Play button (also unlocks audio on the web).
  void playPressed() {
    sound.start();
    if (o.music) sound.setMusic(true);
    sheet = p.seenHow || p.wins > 0 ? Sheet.none : Sheet.how;
    if (sheet == Sheet.how) p.seenHow = true;
    save();
    notifyListeners();
  }

  bool get soundOn => o.music || o.sfx;

  void toggleSound() {
    final on = !soundOn;
    o.music = on;
    o.sfx = on;
    sound.sfx = on;
    sound.start();
    sound.setMusic(on);
    save();
    notifyListeners();
  }

  void setMusic(bool v) {
    o.music = v;
    sound.start();
    sound.setMusic(v);
    save();
    notifyListeners();
  }

  void setSfx(bool v) {
    o.sfx = v;
    sound.sfx = v;
    sound.start();
    save();
    notifyListeners();
  }

  void setHaptics(bool v) {
    o.haptics = v;
    hapticsOn = v;
    if (v) buzz('bump');
    save();
    notifyListeners();
  }

  void lifecycle(bool active) => sound.suspend(!active);
}
