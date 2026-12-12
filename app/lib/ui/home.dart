import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:url_launcher/url_launcher.dart';

import '../art.dart';
import '../engine.dart' show difficultyOf;
import '../game.dart';
import 'board.dart';
import 'sheets.dart';
import 'theme.dart';
import 'widgets.dart';

/// Shows the "All games" link on the title screen. Only the web version links
/// back to the website; tests can turn it on to check the layout.
bool showAllGamesLink = kIsWeb;
const studioUrl = 'https://cyborgshadow.com/';

const cloudSvg =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 120 60"><path d="M20 50 Q0 50 6 36 Q4 22 22 24 Q28 6 50 12 Q66 0 80 16 Q104 12 104 32 Q120 38 108 50Z" fill="#000"/></svg>';

class Home extends StatefulWidget {
  final Game g;
  const Home(this.g, {super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> with WidgetsBindingObserver {
  Game get g => widget.g;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    g.addListener(_changed);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    g.removeListener(_changed);
    super.dispose();
  }

  void _changed() => setState(() {});

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => g.lifecycle(state == AppLifecycleState.resumed);

  KeyEventResult _key(FocusNode _, KeyEvent e) {
    if (e is! KeyDownEvent && e is! KeyRepeatEvent) return KeyEventResult.ignored;
    final k = e.logicalKey;
    if (k == LogicalKeyboardKey.escape) {
      if (g.sheet == Sheet.start) {
        g.playPressed();
      } else if (g.sheet != Sheet.none) {
        g.close();
      } else {
        _toMenu();
      }
      return KeyEventResult.handled;
    }
    if (g.sheet != Sheet.none || g.s == null) return KeyEventResult.ignored;
    final arrows = {
      LogicalKeyboardKey.arrowUp: 0,
      LogicalKeyboardKey.arrowRight: 1,
      LogicalKeyboardKey.arrowDown: 2,
      LogicalKeyboardKey.arrowLeft: 3,
    };
    final dir = arrows[k];
    if (dir != null) {
      g.slide(g.selected, dir);
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.tab) {
      final n = g.s!.pz.shapes.length;
      g.select((g.selected + (HardwareKeyboard.instance.isShiftPressed ? n - 1 : 1)) % n);
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.keyZ) {
      g.undo();
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.keyH) {
      g.hint();
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.keyR) {
      g.restart();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _toMenu() {
    g.click();
    g.goHome();
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final mq = MediaQuery.of(context);
    final w = mq.size.width, h = mq.size.height;
    final narrow = w < 860;
    final landscapeShort = w <= 1100 && h <= 520 && w > h;
    final wide = !narrow || landscapeShort;
    final pad = mq.padding;
    final edge = narrow ? 8.0 : 16.0;
    final headerH = narrow ? 44.0 : 48.0;
    final top = math.max(narrow ? 8.0 : 12.0, pad.top);
    final hh = top + headerH;
    final s = g.s;
    final onTitle = g.sheet == Sheet.start;
    final Widget? back = !onTitle
        ? BackPill('Menu', label: 'Back to menu', onTap: _toMenu)
        : showAllGamesLink
        ? BackPill(
            'All games',
            label: 'Back to all games on cyborgshadow.com',
            onTap: () => launchUrl(Uri.parse(studioUrl), webOnlyWindowName: '_self'),
          )
        : null;

    // The header keeps its size under huge system text so the title and buttons still fit.
    final header = MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.15,
      child: Padding(
        padding: EdgeInsets.fromLTRB(math.max(edge, pad.left), top, math.max(edge, pad.right), 0),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1060),
            child: SizedBox(
              height: headerH,
              child: Row(
                children: [
                  if (back != null) ...[back, SizedBox(width: narrow ? 8 : 14)],
                  if (back == null || !narrow) ...[Hamster(size: narrow ? 38 : 48), const SizedBox(width: 8)],
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Snack Stack',
                        maxLines: 1,
                        softWrap: false,
                        style: fredoka(
                          narrow ? (w <= 360 ? 24 : 26) : 40,
                          p.ink,
                          height: 1.05,
                        ).copyWith(letterSpacing: -0.5),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IcoBtn(
                    g.soundOn ? 'soundOn' : 'soundOff',
                    label: g.soundOn ? 'Mute sound' : 'Turn sound on',
                    size: narrow ? 40 : 44,
                    onTap: g.toggleSound,
                  ),
                  const SizedBox(width: 10),
                  IcoBtn(
                    'menu',
                    label: g.sheet == Sheet.drawer ? 'Close menu' : 'Open menu',
                    size: narrow ? 40 : 44,
                    onTap: () {
                      g.click();
                      g.sheet == Sheet.drawer ? g.close() : g.open(Sheet.drawer);
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    Widget chips() {
      if (s == null) return const SizedBox();
      final par = s.pz.par;
      final tiny = w <= 420;
      return Wrap(
        spacing: tiny ? 6 : 8,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Pill(dark: true, child: Text(g.modeLabel)),
          Semantics(
            label: '${s.moves} moves, best path $par',
            excludeSemantics: true,
            child: Pill(child: Text('Moves ${s.moves}')),
          ),
          Pill(child: Text('Best $par')),
          Pill(child: Text(difficultyOf(par))),
        ],
      );
    }

    final talk = Row(
      children: [
        Bouncy(
          pulse: g.moodPulse,
          shake: g.mood == Mood.worried,
          child: Hamster(size: narrow ? 40 : 52, mood: g.mood),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: CustomPaint(
            painter: _BubbleTail(p.surf),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: narrow ? 10 : 12, vertical: narrow ? 6 : 8),
              decoration: BoxDecoration(color: p.surf, borderRadius: BorderRadius.circular(16)),
              constraints: const BoxConstraints(minHeight: 24),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  g.loading ? 'Shaking the snack bag...' : g.msg,
                  style: nunito(narrow ? 14 : 15, p.ink, weight: 700, height: 1.3),
                ),
              ),
            ),
          ),
        ),
      ],
    );

    final gap = w <= 360 ? 6.0 : 8.0;
    final tools = Row(
      children: [
        Expanded(child: _Tool('undo', 'Undo', g.undo)),
        SizedBox(width: gap),
        Expanded(child: _Tool('restart', 'Restart', g.restart)),
        SizedBox(width: gap),
        Expanded(child: _Tool('hint', 'Hint', g.hint)),
      ],
    );

    final boardArea = s == null
        ? const SizedBox()
        : LayoutBuilder(
            builder: (context, box) {
              final side = math.min(box.maxWidth, box.maxHeight - 8);
              return Align(
                alignment: Alignment.center,
                child: Opacity(
                  opacity: g.loading ? .5 : 1,
                  child: Board(g, size: math.max(120, side)),
                ),
              );
            },
          );

    Widget main;
    if (!wide) {
      main = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          chips(),
          const SizedBox(height: 10),
          Expanded(child: boardArea),
          const SizedBox(height: 8),
          talk,
          const SizedBox(height: 10),
          tools,
        ],
      );
    } else {
      main = Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!landscapeShort) ...[chips(), const SizedBox(height: 10)],
                Expanded(child: boardArea),
              ],
            ),
          ),
          SizedBox(width: landscapeShort ? 16 : 28),
          SizedBox(
            width: landscapeShort ? math.min(320, math.max(220, w * .34)) : 320,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (landscapeShort) ...[chips(), const SizedBox(height: 10)] else const SizedBox(height: 42),
                  talk,
                  const SizedBox(height: 12),
                  tools,
                ],
              ),
            ),
          ),
        ],
      );
    }

    final content = Padding(
      padding: EdgeInsets.fromLTRB(
        math.max(edge, pad.left),
        // The narrow header grew 4px for the back button's tap target; the gap below shrinks to match.
        hh + (narrow ? 6 : 14),
        math.max(edge, pad.right),
        math.max(narrow ? 10 : 16, pad.bottom + 6),
      ),
      child: Center(
        child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 1060), child: main),
      ),
    );

    Widget? sheetBody;
    switch (g.sheet) {
      case Sheet.start:
        sheetBody = startSheet(context, g);
      case Sheet.how:
        sheetBody = howSheet(context, g);
      case Sheet.win:
        sheetBody = winSheet(context, g);
      case Sheet.levels:
        sheetBody = LevelsSheet(g);
      case Sheet.stats:
        sheetBody = StatsSheet(g);
      case Sheet.drawer:
      case Sheet.none:
        sheetBody = null;
    }

    final overlay = g.sheet == Sheet.none
        ? null
        : Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: g.sheet == Sheet.drawer ? g.close : null,
              child: Container(
                color: const Color(0x8C0B1C24),
                padding: g.sheet == Sheet.drawer
                    ? EdgeInsets.only(top: hh)
                    : EdgeInsets.fromLTRB(16 + pad.left, hh + 10, 16 + pad.right, 16 + pad.bottom),
                alignment: g.sheet == Sheet.drawer
                    ? Alignment.topRight
                    : h >= 700
                    ? Alignment.center
                    : Alignment.topCenter,
                child: GestureDetector(
                  onTap: () {},
                  child: g.sheet == Sheet.drawer
                      ? _SlideIn(child: DrawerPanel(g))
                      : _FadeUp(key: ValueKey(g.sheet), child: sheetBody!),
                ),
              ),
            ),
          );

    return PopScope(
      canPop: g.sheet == Sheet.none || g.sheet == Sheet.start,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) g.close();
      },
      child: Focus(
        autofocus: true,
        onKeyEvent: _key,
        child: ColoredBox(
          color: p.bg,
          child: Stack(
            children: [
              Positioned.fill(child: _Sky(color: p.cloud)),
              Positioned.fill(child: content),
              ?overlay,
              Positioned(left: 0, right: 0, top: 0, child: header),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tool extends StatelessWidget {
  final String icon, label;
  final VoidCallback onTap;
  const _Tool(this.icon, this.label, this.onTap);
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Press(
      onTap: onTap,
      color: p.surf,
      shadow: p.line,
      minHeight: 46,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      // Shrinks rather than wraps when the system text is huge or the button is narrow.
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              LineIcon(icon, color: p.ink, size: 20, stroke: 2.6),
              const SizedBox(width: 6),
              Text(label, maxLines: 1, style: fredoka(16, p.ink)),
            ],
          ),
        ),
      ),
    );
  }
}

class _BubbleTail extends CustomPainter {
  final Color c;
  _BubbleTail(this.c);
  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height / 2;
    canvas.drawPath(
      Path()
        ..moveTo(0, y - 7)
        ..lineTo(-7, y)
        ..lineTo(0, y + 7)
        ..close(),
      Paint()..color = c,
    );
  }

  @override
  bool shouldRepaint(covariant _BubbleTail old) => old.c != c;
}

class _SlideIn extends StatefulWidget {
  final Widget child;
  const _SlideIn({required this.child});
  @override
  State<_SlideIn> createState() => _SlideInState();
}

class _SlideInState extends State<_SlideIn> with SingleTickerProviderStateMixin {
  late final c = AnimationController(vsync: this, duration: const Duration(milliseconds: 220))..forward();
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SlideTransition(
    position: Tween(
      begin: const Offset(1, 0),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: c, curve: Curves.easeOut)),
    child: widget.child,
  );
}

class _FadeUp extends StatefulWidget {
  final Widget child;
  const _FadeUp({super.key, required this.child});
  @override
  State<_FadeUp> createState() => _FadeUpState();
}

class _FadeUpState extends State<_FadeUp> with SingleTickerProviderStateMixin {
  late final c = AnimationController(vsync: this, duration: const Duration(milliseconds: 180))..forward();
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: c,
    child: SlideTransition(
      position: Tween(begin: const Offset(0, .04), end: Offset.zero).animate(c),
      child: widget.child,
    ),
  );
}

/// Clouds drifting across the background.
class _Sky extends StatefulWidget {
  final Color color;
  const _Sky({required this.color});
  @override
  State<_Sky> createState() => _SkyState();
}

class _SkyState extends State<_Sky> with SingleTickerProviderStateMixin {
  late final c = AnimationController(vsync: this, duration: const Duration(seconds: 600))..repeat();
  final rnd = math.Random();
  late final clouds = List.generate(6, (k) {
    final dur = 70 + rnd.nextDouble() * 60;
    return (y: 6 + k * 13 + rnd.nextDouble() * 6, size: k.isOdd ? 60.0 : 110.0, dur: dur, off: rnd.nextDouble());
  });
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return const SizedBox();
    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, box) {
          return AnimatedBuilder(
            animation: c,
            builder: (_, _) {
              final secs = c.value * 600;
              return Stack(
                children: [
                  for (final cl in clouds)
                    Positioned(
                      top: box.maxHeight * cl.y / 100,
                      left: -160 + ((secs / cl.dur + cl.off) % 1) * (box.maxWidth + 200),
                      child: SvgPicture.string(
                        cloudSvg,
                        width: cl.size,
                        colorFilter: ColorFilter.mode(widget.color, BlendMode.srcIn),
                      ),
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
