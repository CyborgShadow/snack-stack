// Every sound in Snack Stack is synthesized here, in Dart, when the game starts.
// There are no audio files; the same samples play on web, phones and desktop.
import 'dart:math' as math;
import 'dart:typed_data';

import '../engine.dart' show mulberry;

const int sampleRate = 32000;
const double beat = 60 / 84;
double mf(num m) => 440 * math.pow(2, (m - 69) / 12).toDouble();

/// G major pentatonic, for the plucky melody and the slide notes.
const penta = [67, 69, 71, 74, 76, 79, 81, 83, 86, 88];

/// RBJ biquad, the same filter shapes Web Audio uses.
class _Biquad {
  double b0 = 1, b1 = 0, b2 = 0, a1 = 0, a2 = 0, x1 = 0, x2 = 0, y1 = 0, y2 = 0;
  _Biquad.lowpass(double f, [double q = 0.8]) {
    final w = 2 * math.pi * f / sampleRate, al = math.sin(w) / (2 * q), c = math.cos(w), a0 = 1 + al;
    b0 = (1 - c) / 2 / a0;
    b1 = (1 - c) / a0;
    b2 = b0;
    a1 = -2 * c / a0;
    a2 = (1 - al) / a0;
  }
  _Biquad.bandpass(double f, double q) {
    final w = 2 * math.pi * f / sampleRate, al = math.sin(w) / (2 * q), c = math.cos(w), a0 = 1 + al;
    b0 = al / a0;
    b1 = 0;
    b2 = -al / a0;
    a1 = -2 * c / a0;
    a2 = (1 - al) / a0;
  }
  void _copyState(_Biquad o) {
    x1 = o.x1;
    x2 = o.x2;
    y1 = o.y1;
    y2 = o.y2;
  }

  double run(double x) {
    final y = b0 * x + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2;
    x2 = x1;
    x1 = x;
    y2 = y1;
    y1 = y;
    return y;
  }
}

/// A mix being rendered: a dry bus, an echo send and a reverb send.
class Mix {
  final Float32List dry, echo, verb;
  Mix(double seconds)
    : dry = Float32List((seconds * sampleRate).ceil()),
      echo = Float32List((seconds * sampleRate).ceil()),
      verb = Float32List((seconds * sampleRate).ceil());
  int get length => dry.length;

  /// One note, mirroring the web game's tone(): exponential attack and decay,
  /// optional pitch glide, optional low or band pass filter.
  void tone(
    double f,
    double t,
    double d, {
    String type = 'sine',
    double? from,
    double glide = .06,
    double? to,
    double a = .008,
    double v = .3,
    double? lp,
    bool bp = false,
    double q = 1,
    bool echoSend = false,
    double verbSend = .25,
  }) {
    final start = (t * sampleRate).round(), len = ((d + .05) * sampleRate).round();
    final filter = lp == null ? null : (bp ? _Biquad.bandpass(lp, q) : _Biquad.lowpass(lp));
    var phase = 0.0;
    for (var k = 0; k < len; k++) {
      final idx = start + k;
      if (idx >= length) break;
      final s = k / sampleRate;
      // pitch
      double fr;
      if (from != null && s < glide) {
        fr = from * math.pow(f / from, s / glide);
      } else if (to != null) {
        final t0 = from != null ? glide : 0.0, t1 = d * .8;
        fr = s >= t1 ? to : f * math.pow(to / f, (s - t0) / (t1 - t0));
      } else {
        fr = f;
      }
      phase += fr / sampleRate;
      phase -= phase.floorToDouble();
      double w;
      switch (type) {
        case 'triangle':
          w = 1 - 4 * (phase - .5).abs();
        case 'sawtooth':
          w = 2 * phase - 1;
        default:
          w = math.sin(2 * math.pi * phase);
      }
      // gain envelope: .0001 -> v over a, then -> .0001 at d
      double g;
      if (s < a) {
        g = .0001 * math.pow(v / .0001, s / a);
      } else if (s < d) {
        g = v * math.pow(.0001 / v, (s - a) / (d - a));
      } else {
        g = 0;
      }
      var y = w * g;
      if (filter != null) y = filter.run(y);
      dry[idx] += y;
      verb[idx] += y * verbSend;
      if (echoSend) echo[idx] += y;
    }
  }

  /// Short filtered noise click (paw taps).
  void tick(double freq, double v, double t, math.Random rnd) {
    final start = (t * sampleRate).round(), len = (.08 * sampleRate).round();
    final f = _Biquad.bandpass(freq, 4);
    for (var k = 0; k < len && start + k < length; k++) {
      final s = k / sampleRate;
      final g = s < .06 ? v * math.pow(.0001 / v, s / .06) : 0.0;
      final y = f.run((rnd.nextDouble() * 2 - 1) * g);
      dry[start + k] += y;
      verb[start + k] += y * .18;
    }
  }

  /// A band of noise whose pitch sweeps from [f0] to [f1]: whooshes and crunches.
  void noise(double t, double d, double f0, double f1, double v, math.Random rnd, {double q = 2, double a = .02}) {
    final start = (t * sampleRate).round(), len = (d * sampleRate).round();
    for (var k = 0; k < len && start + k < length; k++) {
      final s = k / sampleRate;
      if (k % 64 == 0) {
        _sweep = _Biquad.bandpass(f0 * math.pow(f1 / f0, s / d), q).._copyState(_sweep);
      }
      final g = s < a ? v * s / a : v * math.pow(.001, (s - a) / (d - a));
      final y = _sweep.run((rnd.nextDouble() * 2 - 1) * g);
      dry[start + k] += y;
      verb[start + k] += y * .15;
    }
  }

  _Biquad _sweep = _Biquad.bandpass(1000, 1);

  /// Echo (delay with filtered feedback) and reverb, then a gentle limiter.
  Float32List finish({double gain = 1, bool wrap = false, int loopLen = 0}) {
    final out = Float32List(length);
    // echo: delay 0.75 beat, feedback .35 through a 1800 Hz low pass
    final dl = (beat * .75 * sampleRate).round();
    final buf = Float32List(dl);
    final lpf = _Biquad.lowpass(1800);
    var p = 0;
    for (var i = 0; i < length; i++) {
      final delayed = buf[p];
      final y = lpf.run(delayed);
      buf[p] = echo[i] + y * .35;
      p = (p + 1) % dl;
      out[i] = dry[i] + y;
      verb[i] += y * .5;
    }
    // reverb: Schroeder (4 combs, 2 allpasses), about a 2.5 s tail
    const combs = [1557, 1617, 1491, 1422];
    const fb = [.84, .83, .85, .82];
    final rev = Float32List(length);
    for (var c = 0; c < combs.length; c++) {
      final n = (combs[c] * sampleRate / 44100).round();
      final cb = Float32List(n);
      var lp = 0.0;
      var j = 0;
      for (var i = 0; i < length; i++) {
        final y = cb[j];
        lp = y * .7 + lp * .3;
        cb[j] = verb[i] + lp * fb[c];
        j = (j + 1) % n;
        rev[i] += y * .25;
      }
    }
    for (final ap in const [556, 225]) {
      final n = (ap * sampleRate / 44100).round();
      final ab = Float32List(n);
      var j = 0;
      for (var i = 0; i < length; i++) {
        final bo = ab[j];
        final x = rev[i];
        ab[j] = x + bo * .5;
        rev[i] = bo - x * .5;
        j = (j + 1) % n;
      }
    }
    for (var i = 0; i < length; i++) {
      out[i] += rev[i] * .6;
    }
    if (wrap && loopLen > 0) {
      for (var i = loopLen; i < length; i++) {
        out[i % loopLen] += out[i];
      }
    }
    final n = wrap && loopLen > 0 ? loopLen : length;
    final res = Float32List(n);
    for (var i = 0; i < n; i++) {
      final x = out[i] * gain;
      res[i] = x / (1 + x.abs() * .6); // soft limiter, like the compressor on the web
    }
    return res;
  }
}

/// All sound effects, rendered once. Some have a few variants so repeats don't sound robotic.
Map<String, List<Float32List>> renderSfx() {
  final rnd = math.Random(7);
  final out = <String, List<Float32List>>{};
  Float32List one(double secs, void Function(Mix m) f) {
    final m = Mix(secs);
    f(m);
    return m.finish(gain: .7);
  }

  // A snack gliding across the bedding: soft whoosh plus a note that rises with the distance.
  out['slide'] = [
    for (var k = 0; k < 6; k++)
      one(.9, (m) {
        m.noise(0, .16 + k * .03, 700, 2200 + k * 300, .22, rnd);
        m.tone(mf(penta[k + 1]), .02, .22, type: 'triangle', from: mf(penta[k + 1]) * .8, v: .05);
      }),
  ];
  // Wooden little knock when it bumps into something.
  out['bump'] = [
    for (var k = 0; k < 3; k++)
      one(.7, (m) {
        m.tone(170.0 + k * 25, 0, .14, from: 260.0 + k * 25, glide: .03, v: .35);
        m.tick(900 + k * 150.0, .12, 0, rnd);
      }),
  ];
  // Hamster zooming: a happy squeak.
  out['squeak'] = [
    for (var k = 0; k < 3; k++)
      one(.8, (m) {
        final f = 1500.0 + k * 220;
        m.tone(f * 1.35, 0, .09, from: f, glide: .05, v: .07);
        m.tone(f * 1.5, .1, .08, from: f * 1.1, glide: .04, v: .055);
      }),
  ];
  // Tried to move something that is already against a wall.
  out['nope'] = [one(.6, (m) => m.tone(220, 0, .12, type: 'triangle', from: 260, v: .12))];
  out['undo'] = [one(.6, (m) => m.tone(mf(79), 0, .12, type: 'triangle', from: mf(86), glide: .08, v: .06))];
  out['click'] = [one(.4, (m) => m.tone(mf(88), 0, .07, type: 'triangle', v: .022))];
  out['hint'] = [
    one(1.8, (m) {
      final ns = [79, 83, 86, 91];
      for (var k = 0; k < ns.length; k++) {
        m.tone(mf(ns[k]), k * .07, .6, v: .1);
      }
    }),
  ];
  out['stuck'] = [
    one(2.0, (m) {
      final ns = [74, 71, 67, 62];
      for (var k = 0; k < ns.length; k++) {
        m.tone(mf(ns[k]), k * .16, .45, type: 'triangle', v: .12);
      }
    }),
  ];
  // Seed found: crunchy nibbles, then a bright arpeggio.
  out['win'] = [
    one(5, (m) {
      for (var k = 0; k < 5; k++) {
        m.noise(k * .11, .07, 2500, 1800, .3, rnd, q: 3, a: .004);
      }
      final ns = [67, 71, 74, 79, 83, 86, 91];
      for (var k = 0; k < ns.length; k++) {
        m.tone(mf(ns[k]), .6 + k * .08, .9, v: .13, echoSend: true);
      }
      for (final n in [55, 59, 62, 67]) {
        m.tone(mf(n), 1.2, 2.2, type: 'triangle', a: .05, v: .07);
      }
      final f = 1700.0;
      m.tone(f * 1.4, 1.5, .1, from: f, glide: .05, v: .07);
      m.tone(f * 1.6, 1.65, .12, from: f * 1.1, glide: .05, v: .06);
    }),
  ];
  out['level'] = [
    one(2.2, (m) {
      final ns = [79, 83, 86, 91];
      for (var k = 0; k < ns.length; k++) {
        m.tone(mf(ns[k]), k * .12, .7, v: .12);
      }
    }),
  ];
  return out;
}

/// A bouncy little loop in G: Gmaj7 Em7 Cmaj7 D7, then Bm7 Em7 Am7 D7, with soft pads,
/// a plucked bass and a wandering pentatonic melody. 16 bars, rendered so the end
/// wraps onto the start without a click.
Future<Float32List> renderMusic({Future<void> Function()? yieldFn}) async {
  const prog = [
    [
      [55, 59, 62, 66],
      [52, 55, 59, 62],
      [48, 52, 55, 59],
      [50, 54, 57, 60],
    ],
    [
      [47, 50, 54, 57],
      [52, 55, 59, 62],
      [45, 48, 52, 55],
      [50, 54, 57, 60],
    ],
  ];
  const bars = 16, steps = bars * 8;
  final loopSecs = steps * beat / 2;
  final m = Mix(loopSecs + 6);
  final rnd = mulberry(84);
  var walk = 4;
  for (var s = 0; s < steps; s++) {
    final t = s * beat / 2, bar = s >> 3, e = s & 7;
    final ch = prog[(bar >> 2) & 1][bar % 4];
    if (e == 0) {
      for (var k = 0; k < ch.length; k++) {
        m.tone(mf(ch[k]), t + k * .02, beat * 4 + .8, type: 'triangle', a: .5, v: .028, lp: 1000, verbSend: 1);
      }
    }
    // plucky bass: root on 1, fifth on 3, a passing note on the "and" of 4
    if (e == 0) m.tone(mf(ch[0] - 12), t, beat * .9, type: 'triangle', a: .01, v: .2, lp: 700, verbSend: .3);
    if (e == 4) m.tone(mf(ch[0] - 5), t, beat * .9, type: 'triangle', a: .01, v: .16, lp: 700, verbSend: .3);
    if (e == 7 && bar.isOdd) {
      m.tone(mf(ch[0] - 10), t, beat * .4, type: 'triangle', a: .01, v: .1, lp: 700, verbSend: .3);
    }
    final quiet = bar % 8 == 7;
    final p = quiet ? .1 : (e.isOdd ? .25 : .5);
    if (rnd() < p) {
      walk = math.max(0, math.min(penta.length - 1, walk + (rnd() * 5).floor() - 2));
      final n = penta[walk] - 12;
      m.tone(mf(n), t, beat * .7, v: .07, a: .004, echoSend: true, verbSend: .8);
      m.tone(mf(n + 12), t, beat * .25, type: 'triangle', v: .014, a: .004, verbSend: .8);
    }
    if (yieldFn != null && e == 7) await yieldFn();
  }
  return m.finish(gain: .62, wrap: true, loopLen: (loopSecs * sampleRate).round());
}

/// 16-bit mono WAV file bytes for native players.
Uint8List toWav(Float32List s) {
  final data = ByteData(44 + s.length * 2);
  void str(int o, String v) {
    for (var i = 0; i < v.length; i++) {
      data.setUint8(o + i, v.codeUnitAt(i));
    }
  }

  str(0, 'RIFF');
  data.setUint32(4, 36 + s.length * 2, Endian.little);
  str(8, 'WAVE');
  str(12, 'fmt ');
  data.setUint32(16, 16, Endian.little);
  data.setUint16(20, 1, Endian.little);
  data.setUint16(22, 1, Endian.little);
  data.setUint32(24, sampleRate, Endian.little);
  data.setUint32(28, sampleRate * 2, Endian.little);
  data.setUint16(32, 2, Endian.little);
  data.setUint16(34, 16, Endian.little);
  str(36, 'data');
  data.setUint32(40, s.length * 2, Endian.little);
  for (var i = 0; i < s.length; i++) {
    data.setInt16(44 + i * 2, (s[i].clamp(-1.0, 1.0) * 32767).round(), Endian.little);
  }
  return data.buffer.asUint8List();
}
