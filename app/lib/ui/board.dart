import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../art.dart';
import '../engine.dart';
import '../game.dart';
import 'theme.dart';

/// The burrow: bedding tray, pebbles, the seed, and the snacks you swipe.
class Board extends StatefulWidget {
  final Game g;
  final double size;
  const Board(this.g, {super.key, required this.size});
  @override
  State<Board> createState() => _BoardState();
}

class _BoardState extends State<Board> with TickerProviderStateMixin {
  Game get g => widget.g;
  int? _dragPiece;
  Offset _drag = Offset.zero;
  bool _used = false;

  late final _glow = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))..repeat();
  late final _burst = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));
  bool _wasDone = false;

  @override
  void dispose() {
    _glow.dispose();
    _burst.dispose();
    super.dispose();
  }

  int? _pieceAt(Offset local, Play c, double cell, double pad) {
    final x = ((local.dx - pad) / cell).floor(), y = ((local.dy - pad) / cell).floor();
    if (x < 0 || y < 0 || x >= c.pz.w || y >= c.pz.h) return null;
    final v = c.pz.grid(c.pos)[y * c.pz.w + x];
    return v >= 0 ? v : null;
  }

  @override
  Widget build(BuildContext context) {
    final c = g.s;
    final p = Pal.of(context);
    if (c == null) return SizedBox(width: widget.size, height: widget.size);
    final pz = c.pz;
    final pad = math.max(6.0, widget.size * .025);
    final cell = (widget.size - pad * 2) / math.max(pz.w, pz.h);
    final bw = cell * pz.w + pad * 2, bh = cell * pz.h + pad * 2;
    final reduce = MediaQuery.disableAnimationsOf(context);
    if (c.done && !_wasDone) _burst.forward(from: 0);
    _wasDone = c.done;

    Rect rectOf(int piece) {
      final s = pz.shapes[piece];
      final at = c.pos[piece];
      return Rect.fromLTWH(pad + (at % pz.w) * cell, pad + (at ~/ pz.w) * cell, s.w * cell, s.h * cell);
    }

    final children = <Widget>[];
    // bedding cells
    children.add(Positioned.fill(child: CustomPaint(painter: _Bedding(pz, cell, pad, p))));
    // seed (hidden under Biscuit once eaten)
    final sx = pad + (pz.seedCell % pz.w) * cell, sy = pad + (pz.seedCell ~/ pz.w) * cell;
    if (!c.done) {
      children.add(
        Positioned(
          left: sx,
          top: sy,
          width: cell,
          height: cell,
          child: AnimatedBuilder(
            animation: _glow,
            builder: (_, child) {
              final t = reduce ? .5 : (math.sin(_glow.value * 2 * math.pi) + 1) / 2;
              return Container(
                margin: EdgeInsets.all(cell * .035),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(cell * .2),
                  color: sunflower,
                  border: Border.all(
                    color: plum.withValues(alpha: .35 + .35 * t),
                    width: math.max(2, cell * .04),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: sunflower.withValues(alpha: .5 + .4 * t),
                      blurRadius: cell * .25,
                      spreadRadius: cell * .04 * t,
                    ),
                  ],
                ),
                child: Transform.scale(scale: .9 + .08 * t, child: child),
              );
            },
            child: Svg(seedSvg, width: cell, height: cell),
          ),
        ),
      );
    }
    // pebbles
    for (var i = 0; i < pz.w * pz.h; i++) {
      if (!pz.rock[i]) continue;
      children.add(
        Positioned(
          left: pad + (i % pz.w) * cell,
          top: pad + (i ~/ pz.w) * cell,
          width: cell,
          height: cell,
          child: Padding(
            padding: EdgeInsets.all(cell * .06),
            child: Svg(pebbleSvg, width: cell, height: cell),
          ),
        ),
      );
    }
    // snacks, then Biscuit on top
    final hint = g.hintMove;
    for (final i in [for (var k = 1; k < pz.shapes.length; k++) k, 0]) {
      final r = rectOf(i);
      final s = pz.shapes[i];
      final moved = g.fx != null && g.fx!.piece == i && !g.fx!.blocked;
      final dist = moved ? c.history.last.d : 1;
      final art = i == 0
          ? Hamster(size: cell, mood: c.done ? Mood.munch : (g.selected == 0 && !c.done ? Mood.happy : Mood.idle))
          : Svg(snackSvg(s.w, s.h, i), width: r.width, height: r.height);
      children.add(
        AnimatedPositioned(
          key: ValueKey('piece$i'),
          duration: reduce ? Duration.zero : Duration(milliseconds: moved ? Game.slideMs(dist) : 160),
          curve: Curves.easeOutBack,
          left: r.left,
          top: r.top,
          width: r.width,
          height: r.height,
          child: _Wiggle(
            pulse: g.fx?.piece == i ? g.fx!.id : 0,
            dir: g.fx?.dir ?? 0,
            blocked: g.fx?.blocked ?? false,
            reduce: reduce,
            child: Semantics(
              label: i == 0 ? 'Biscuit the hamster' : snackName(s.w, s.h, i),
              selected: g.selected == i,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  if (g.selected == i && !c.done)
                    Positioned.fill(
                      child: Container(
                        margin: EdgeInsets.all(cell * .03),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(cell * .3),
                          color: (hint?.p == i ? sunflower : const Color(0xFFFFFFFF)).withValues(
                            alpha: hint?.p == i ? .7 : .35,
                          ),
                        ),
                      ),
                    ),
                  Positioned.fill(
                    child: Padding(padding: EdgeInsets.all(i == 0 ? cell * .02 : cell * .04), child: art),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    // hint arrow
    if (hint != null && !c.done) {
      final r = rectOf(hint.p);
      final a = cell * .62;
      final ax = r.center.dx + dxs[hint.dir] * (r.width / 2 + a * .2) - a / 2;
      final ay = r.center.dy + dys[hint.dir] * (r.height / 2 + a * .2) - a / 2;
      children.add(
        Positioned(
          left: ax.clamp(0, bw - a),
          top: ay.clamp(0, bh - a),
          width: a,
          height: a,
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _glow,
              builder: (_, child) {
                final t = reduce ? 0.0 : math.sin(_glow.value * 4 * math.pi) * a * .1;
                return Transform.translate(offset: Offset(dxs[hint.dir] * t, dys[hint.dir] * t), child: child);
              },
              child: Container(
                decoration: BoxDecoration(
                  color: accent,
                  shape: BoxShape.circle,
                  border: Border.all(color: plum, width: 2.5),
                ),
                child: Center(
                  child: Transform.rotate(
                    angle: (hint.dir - 1) * math.pi / 2,
                    child: LineIcon('arrow', color: const Color(0xFFFFFFFF), size: a * .62, stroke: 3.4),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }
    // happy burst on the win
    children.add(
      Positioned.fill(
        child: IgnorePointer(
          child: AnimatedBuilder(
            animation: _burst,
            builder: (_, _) => CustomPaint(painter: _Burst(_burst.value, Offset(sx + cell / 2, sy + cell / 2), cell)),
          ),
        ),
      ),
    );

    return Semantics(
      label: 'Burrow, ${pz.w} by ${pz.h}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: (d) {
          final i = _pieceAt(d.localPosition, c, cell, pad);
          if (i != null) g.select(i);
        },
        onPanStart: (d) {
          _dragPiece = _pieceAt(d.localPosition, c, cell, pad);
          _drag = Offset.zero;
          _used = false;
        },
        onPanUpdate: (d) {
          if (_dragPiece == null || _used) return;
          _drag += d.delta;
          final th = math.max(10.0, cell * .22);
          if (_drag.distance < th) return;
          final dir = _drag.dx.abs() > _drag.dy.abs() ? (_drag.dx > 0 ? 1 : 3) : (_drag.dy > 0 ? 2 : 0);
          _used = true;
          g.slide(_dragPiece!, dir);
        },
        onPanEnd: (_) => _dragPiece = null,
        child: Container(
          width: bw,
          height: bh,
          decoration: BoxDecoration(
            color: p.tray,
            borderRadius: BorderRadius.circular(cell * .38),
            border: Border.all(color: p.rim, width: 4),
            boxShadow: [BoxShadow(color: p.rim.withValues(alpha: .9), offset: const Offset(0, 6))],
          ),
          child: Stack(clipBehavior: Clip.none, children: children),
        ),
      ),
    );
  }
}

/// Little nudge: a bump at the end of a slide, or a shake when a snack can't move.
class _Wiggle extends StatefulWidget {
  final int pulse, dir;
  final bool blocked, reduce;
  final Widget child;
  const _Wiggle({
    required this.pulse,
    required this.dir,
    required this.blocked,
    required this.reduce,
    required this.child,
  });
  @override
  State<_Wiggle> createState() => _WiggleState();
}

class _WiggleState extends State<_Wiggle> with SingleTickerProviderStateMixin {
  late final c = AnimationController(vsync: this, duration: const Duration(milliseconds: 240));
  @override
  void didUpdateWidget(covariant _Wiggle old) {
    super.didUpdateWidget(old);
    if (widget.pulse != old.pulse && widget.pulse != 0 && widget.blocked && !widget.reduce) c.forward(from: 0);
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: c,
    child: widget.child,
    builder: (_, child) {
      final t = c.value;
      final k = math.sin(t * math.pi * 3) * (1 - t) * 5;
      return Transform.translate(offset: Offset(dxs[widget.dir] * k, dys[widget.dir] * k), child: child);
    },
  );
}

class _Bedding extends CustomPainter {
  final Puzzle pz;
  final double cell, pad;
  final Pal p;
  _Bedding(this.pz, this.cell, this.pad, this.p);
  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint()..color = p.cell;
    final chip = Paint()
      ..color = p.ink.withValues(alpha: .07)
      ..strokeWidth = math.max(1.2, cell * .025)
      ..strokeCap = StrokeCap.round;
    final rnd = mulberry(pz.seedCell * 31 + pz.w);
    for (var y = 0; y < pz.h; y++) {
      for (var x = 0; x < pz.w; x++) {
        final r = Rect.fromLTWH(pad + x * cell, pad + y * cell, cell, cell).deflate(cell * .035);
        canvas.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(cell * .2)), fill);
        // a few wood shavings per cell
        for (var k = 0; k < 3; k++) {
          final cx = r.left + r.width * (.2 + rnd() * .6), cy = r.top + r.height * (.2 + rnd() * .6);
          final a = rnd() * math.pi, l = cell * .07;
          canvas.drawLine(
            Offset(cx - math.cos(a) * l, cy - math.sin(a) * l),
            Offset(cx + math.cos(a) * l, cy + math.sin(a) * l),
            chip,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _Bedding old) => old.pz != pz || old.cell != cell || old.p != p;
}

class _Burst extends CustomPainter {
  final double t;
  final Offset at;
  final double cell;
  _Burst(this.t, this.at, this.cell);
  static const _colors = [
    Color(0xFFFF3D7F),
    Color(0xFFFFC93C),
    Color(0xFF5468FF),
    Color(0xFF3FCF6B),
    Color(0xFFFF8A2A),
  ];
  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;
    final e = Curves.easeOut.transform(t);
    for (var k = 0; k < 14; k++) {
      final a = k / 14 * 2 * math.pi + .3;
      final d = cell * (.4 + 1.3 * e) * (k.isEven ? 1 : .75);
      final paint = Paint()..color = _colors[k % _colors.length].withValues(alpha: 1 - t);
      final c = at + Offset(math.cos(a) * d, math.sin(a) * d);
      final r = cell * .09 * (1 - t * .5);
      if (k % 3 == 0) {
        canvas.drawCircle(c, r, paint);
      } else {
        canvas.save();
        canvas.translate(c.dx, c.dy);
        canvas.rotate(a + t * 4);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: r * 2.4, height: r * 1.2),
            Radius.circular(r * .4),
          ),
          paint,
        );
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(covariant _Burst old) => old.t != t;
}
