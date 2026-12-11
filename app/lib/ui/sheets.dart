import 'package:flutter/widgets.dart';
import 'package:url_launcher/url_launcher.dart';

import '../art.dart';
import '../engine.dart' show recipeFor, difficultyOf;
import '../game.dart';
import 'theme.dart';
import 'widgets.dart';

void openUrl(String url) => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
const privacyUrl = 'https://cyborgshadow.com/privacy.html';
const termsUrl = 'https://cyborgshadow.com/terms.html';

/// Card that holds a pop-up's content; scrolls when the text is large.
class SheetCard extends StatelessWidget {
  final List<Widget> children;
  final bool center;
  const SheetCard({super.key, required this.children, this.center = false});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final w = MediaQuery.sizeOf(context).width;
    final small = w <= 600;
    final maxW = w > 600 && w <= 1100 ? 520.0 : 460.0;
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxW),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: p.panel,
          border: Border.all(color: p.line, width: 4),
          borderRadius: BorderRadius.circular(small ? 18 : 22),
          boxShadow: [BoxShadow(color: p.line, offset: const Offset(0, 8))],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(small ? 14 : 18),
          child: SingleChildScrollView(
            padding: EdgeInsets.all(small ? 16 : 20),
            child: Column(
              crossAxisAlignment: center ? CrossAxisAlignment.center : CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var k = 0; k < children.length; k++) ...[if (k > 0) const SizedBox(height: 14), children[k]],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Widget h2(BuildContext c, String t, {double? size, TextAlign align = TextAlign.start}) {
  final small = MediaQuery.sizeOf(c).width <= 600;
  return Semantics(
    header: true,
    child: Text(t, textAlign: align, style: fredoka(size ?? (small ? 24 : 28), Pal.of(c).ink)),
  );
}

Widget stat(BuildContext c, String t, {TextAlign align = TextAlign.start, double weight = 700}) => Text(
  t,
  textAlign: align,
  style: nunito(16, Pal.of(c).soft, weight: weight),
);

/// Two buttons side by side on wide screens, stacked on phones.
Widget pair(BuildContext c, Widget a, Widget b) {
  if (MediaQuery.sizeOf(c).width >= 600 && MediaQuery.textScalerOf(c).scale(10) <= 13) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: a),
          const SizedBox(width: 10),
          Expanded(child: b),
        ],
      ),
    );
  }
  return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [a, const SizedBox(height: 10), b]);
}

class BigBtn extends StatelessWidget {
  final Widget art;
  final String title, sub;
  final bool hot;
  final VoidCallback onTap;
  const BigBtn({
    super.key,
    required this.art,
    required this.title,
    required this.sub,
    this.hot = false,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Press(
      onTap: onTap,
      color: hot ? accent : p.surf,
      shadow: p.line,
      radius: 16,
      minHeight: 64,
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      child: Row(
        children: [
          SizedBox(width: 44, height: 44, child: art),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: fredoka(19, hot ? const Color(0xFFFFFFFF) : p.ink)),
                Text(sub, style: nunito(14, hot ? const Color(0xFFFFE3EE) : p.soft, weight: 700, height: 1.3)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Widget stars(int n, {double size = 20}) => Row(
  mainAxisSize: MainAxisSize.min,
  children: [for (var k = 0; k < 3; k++) Star(k < n, size: size)],
);

// ---------------------------------------------------------------- sheets

Widget startSheet(BuildContext c, Game g) {
  final small = MediaQuery.sizeOf(c).width <= 600;
  return SheetCard(
    center: true,
    children: [
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Svg(snackSvg(1, 1, 1), width: small ? 40 : 52, height: small ? 40 : 52),
          Bob(size: small ? 96 : 120, mood: Mood.happy),
          Svg(seedSvg, width: small ? 44 : 56, height: small ? 44 : 56),
        ],
      ),
      h2(c, 'Snack Stack', size: small ? 38 : 46, align: TextAlign.center),
      Transform.translate(
        offset: const Offset(0, -10),
        child: Text('Hamster Slide Puzzle', textAlign: TextAlign.center, style: fredoka(small ? 19 : 23, accent)),
      ),
      stat(c, 'Biscuit the hamster smells a sunflower seed. Slide the snacks out of the way!', align: TextAlign.center),
      SizedBox(
        width: double.infinity,
        child: Btn('Play', hot: true, fontSize: 20, minHeight: 56, onTap: g.playPressed),
      ),
      SizedBox(
        width: double.infinity,
        child: pair(
          c,
          Btn(g.o.music ? 'Music on' : 'Music off', onTap: () => g.setMusic(!g.o.music)),
          Btn(g.o.sfx ? 'Sounds on' : 'Sounds off', onTap: () => g.setSfx(!g.o.sfx)),
        ),
      ),
    ],
  );
}

Widget howSheet(BuildContext c, Game g) {
  final p = Pal.of(c);
  Widget rule(Widget art, String text) => Row(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      SizedBox(width: 48, height: 48, child: art),
      const SizedBox(width: 12),
      Expanded(child: Text(text, style: nunito(16, p.ink, weight: 700, height: 1.35))),
    ],
  );
  return SheetCard(
    children: [
      h2(c, 'How to play'),
      rule(const Hamster(size: 48), 'Get Biscuit onto the sunflower seed.'),
      rule(
        Svg(snackSvg(2, 1, 1), width: 48, height: 24),
        'Swipe any snack, or Biscuit, and it slides until it bumps into something. No stopping halfway!',
      ),
      rule(Svg(pebbleSvg, width: 48, height: 48), 'Pebbles and the burrow walls never move. Use them as stoppers.'),
      rule(stars(3, size: 15), 'Match the best path for three stars. Any finish earns at least one.'),
      rule(
        LineIcon('undo', color: p.ink, size: 30),
        'Stuck? Undo, restart, or tap Hint and Biscuit will point the way.',
      ),
      Text(
        'On a keyboard: tap a snack, then use the arrow keys. Z undoes, H hints.',
        style: nunito(14, p.soft, weight: 700, height: 1.35),
      ),
      Btn('Let\'s go!', hot: true, onTap: g.close),
    ],
  );
}

Widget winSheet(BuildContext c, Game g) {
  final s = g.s!;
  final small = MediaQuery.sizeOf(c).width <= 600;
  final daily = s.kind == 'daily';
  return SheetCard(
    center: true,
    children: [
      Bob(size: small ? 96 : 116, mood: Mood.munch),
      h2(c, daily ? 'Daily snack done!' : 'Level ${s.level} done!', align: TextAlign.center),
      stars(g.winStars, size: small ? 38 : 46),
      stat(c, g.winNote + (g.winRecord ? ' A new personal best!' : ''), align: TextAlign.center),
      if (daily && g.p.streak > 1) stat(c, '${g.p.streak}-day streak. Biscuit is impressed.', align: TextAlign.center),
      SizedBox(
        width: double.infinity,
        child: pair(
          c,
          Btn(daily ? 'Back to levels' : 'Next level', hot: true, onTap: g.next),
          Btn(g.winStars < 3 ? 'Try for 3 stars' : 'Play again', onTap: g.restart),
        ),
      ),
    ],
  );
}

class LevelsSheet extends StatelessWidget {
  final Game g;
  const LevelsSheet(this.g, {super.key});
  @override
  Widget build(BuildContext c) {
    final p = Pal.of(c);
    final now = DateTime.now();
    final dd = g.p.daily[dayKey(now)];
    final top = g.p.level;
    final shown = ((top + 11) ~/ 12) * 12 + 12;
    final scale = MediaQuery.textScalerOf(c).scale(10) / 10;
    return SheetCard(
      children: [
        h2(c, 'Pick a burrow'),
        BigBtn(
          art: const Hamster(size: 44, mood: Mood.happy),
          title: 'Level $top',
          sub: '${recipeFor(top).w}×${recipeFor(top).h} burrow · your next one',
          hot: true,
          onTap: () {
            g.close();
            g.startLevel(top);
          },
        ),
        BigBtn(
          art: Svg(seedSvg, width: 44, height: 44),
          title: 'Daily snack',
          sub:
              '${dayLabel(now)} · ${dd != null ? 'done in $dd moves' : 'new today'}'
              '${g.p.streak > 1 ? ' · ${g.p.streak}-day streak' : ''}',
          onTap: g.startDaily,
        ),
        Text('All levels', style: nunito(15, p.soft, weight: 700)),
        LayoutBuilder(
          builder: (context, box) {
            final per = (box.maxWidth / (64 * scale)).floor().clamp(3, 8);
            final w = (box.maxWidth - (per - 1) * 8) / per;
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var l = 1; l <= shown; l++)
                  SizedBox(
                    width: w,
                    child: _LevelTile(g, l, locked: l > top),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _LevelTile extends StatelessWidget {
  final Game g;
  final int level;
  final bool locked;
  const _LevelTile(this.g, this.level, {required this.locked});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final st = g.p.starsOf(level);
    final current = g.s?.kind == 'level' && g.s?.level == level;
    return Opacity(
      opacity: locked ? .45 : 1,
      child: Press(
        label: locked ? 'Level $level, locked' : 'Level $level, $st stars',
        onTap: locked
            ? null
            : () {
                g.close();
                g.startLevel(level);
              },
        color: current ? p.ink : p.surf,
        shadow: locked ? const Color(0x00000000) : p.line,
        radius: 12,
        minHeight: 52,
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 5),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('$level', style: fredoka(18, current ? p.bg : p.ink, height: 1.1)),
            const SizedBox(height: 2),
            FittedBox(child: stars(st, size: 12)),
          ],
        ),
      ),
    );
  }
}

class StatsSheet extends StatelessWidget {
  final Game g;
  const StatsSheet(this.g, {super.key});
  @override
  Widget build(BuildContext c) {
    final p = Pal.of(c);
    final pr = g.p;
    final beaten = pr.level - 1;
    Widget tile(String big, String small) => Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      decoration: BoxDecoration(color: p.surf, borderRadius: BorderRadius.circular(14)),
      child: Column(
        children: [
          Text(big, textAlign: TextAlign.center, style: fredoka(26, p.ink)),
          Text(small, textAlign: TextAlign.center, style: nunito(13, p.soft, weight: 800, height: 1.2)),
        ],
      ),
    );
    final tiles = [
      tile('$beaten', 'levels done'),
      tile('${pr.totalStars}', 'stars'),
      tile('${pr.threeStars}', 'perfect finishes'),
      tile('${pr.daily.length}', 'daily snacks'),
      tile('${pr.bestStreak}', 'best daily streak'),
      tile('${pr.moves}', 'snacks slid'),
    ];
    return SheetCard(
      children: [
        h2(c, 'Your progress'),
        LayoutBuilder(
          builder: (context, box) {
            final per = box.maxWidth >= 380 && MediaQuery.textScalerOf(c).scale(10) <= 14 ? 3 : 2;
            final w = (box.maxWidth - (per - 1) * 8) / per;
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [for (final t in tiles) SizedBox(width: w, child: t)],
            );
          },
        ),
        stat(c, 'Everything stays on this device. Nothing is ever sent anywhere.'),
        Btn('Close', onTap: g.close),
      ],
    );
  }
}

class DrawerPanel extends StatelessWidget {
  final Game g;
  const DrawerPanel(this.g, {super.key});
  @override
  Widget build(BuildContext c) {
    final p = Pal.of(c);
    final w = MediaQuery.sizeOf(c).width;
    Widget item(String icon, String title, VoidCallback onTap, {String? sub}) => Press(
      onTap: onTap,
      color: p.surf,
      shadow: p.line,
      minHeight: 52,
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
      child: Row(
        children: [
          LineIcon(icon, color: p.ink),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: fredoka(17, p.ink)),
                if (sub != null) Text(sub, style: nunito(13, p.soft, weight: 700, height: 1.3)),
              ],
            ),
          ),
        ],
      ),
    );
    Widget link(String text, String url) => Semantics(
      link: true,
      child: GestureDetector(
        onTap: () => openUrl(url),
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: Text(
            text,
            style: nunito(
              13,
              p.soft,
              weight: 800,
            ).copyWith(decoration: TextDecoration.underline, decorationColor: p.soft),
          ),
        ),
      ),
    );
    final pad = MediaQuery.paddingOf(c);
    return Container(
      width: w * .88 < 340 ? w * .88 : 340,
      decoration: BoxDecoration(
        color: p.panel,
        border: Border(
          left: BorderSide(color: p.line, width: 4),
          top: BorderSide(color: p.line, width: 4),
        ),
        borderRadius: const BorderRadius.only(topLeft: Radius.circular(18)),
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.only(topLeft: Radius.circular(14)),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(16, 14, 16 + pad.right, 16 + pad.bottom),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Semantics(header: true, child: Text('Menu', style: fredoka(26, p.ink, height: 1.15))),
                  ),
                  IcoBtn(
                    'close',
                    label: 'Close menu',
                    onTap: () {
                      g.click();
                      g.close();
                    },
                  ),
                ],
              ),
              const SizedBox(height: 10),
              item('grid', 'Levels', () {
                g.click();
                g.open(Sheet.levels);
              }, sub: 'Pick any level you\'ve reached'),
              const SizedBox(height: 8),
              item(
                'sun',
                'Daily snack',
                () {
                  g.click();
                  g.startDaily();
                },
                sub: g.p.daily.containsKey(dayKey(DateTime.now()))
                    ? 'Done today. Play again?'
                    : 'A new burrow every day',
              ),
              const SizedBox(height: 8),
              item('restart', 'Restart this burrow', g.restart),
              const SizedBox(height: 8),
              item('help', 'How to play', () {
                g.click();
                g.open(Sheet.how);
              }),
              const SizedBox(height: 8),
              item('stats', 'Your progress', () {
                g.click();
                g.open(Sheet.stats);
              }),
              const SizedBox(height: 16),
              Text('Settings', style: nunito(15, p.soft, weight: 700)),
              const SizedBox(height: 8),
              Toggle('Music', 'A bouncy little tune.', value: g.o.music, onChanged: g.setMusic),
              const SizedBox(height: 8),
              Toggle('Sounds', 'Whooshes, bumps and squeaks.', value: g.o.sfx, onChanged: g.setSfx),
              const SizedBox(height: 8),
              Toggle('Vibration', 'A tiny buzz when snacks bump.', value: g.o.haptics, onChanged: g.setHaptics),
              const SizedBox(height: 16),
              Text(
                'No ads. No tracking. Your progress stays on this device.',
                style: nunito(13, p.soft, weight: 700, height: 1.35),
              ),
              const SizedBox(height: 6),
              Wrap(spacing: 14, runSpacing: 4, children: [link('Privacy policy', privacyUrl), link('Terms', termsUrl)]),
            ],
          ),
        ),
      ),
    );
  }
}

String levelLabel(Game g) {
  final s = g.s;
  if (s == null) return '';
  return difficultyOf(s.pz.par);
}
