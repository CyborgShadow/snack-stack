// All of Snack Stack's art: original SVG drawings of Biscuit the hamster, the
// sunflower seed, pebbles and the snacks. Drawn on a 100-unit grid per cell.
import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

const _ink = '#2a1442';
const _sw = 'stroke="$_ink" stroke-width="3.5" stroke-linejoin="round" stroke-linecap="round"';

/// Biscuit's faces.
enum Mood { idle, happy, munch, sleepy, worried }

String hamsterSvg(Mood mood) {
  final eyes = switch (mood) {
    Mood.happy || Mood.munch =>
      '<path d="M31 53 Q37 45 43 53M57 53 Q63 45 69 53" fill="none" stroke="$_ink" stroke-width="3.4" stroke-linecap="round"/>',
    Mood.sleepy =>
      '<path d="M31 52 Q37 57 43 52M57 52 Q63 57 69 52" fill="none" stroke="$_ink" stroke-width="3.2" stroke-linecap="round"/>',
    Mood.worried =>
      '<circle cx="37" cy="52" r="5" fill="$_ink"/><circle cx="63" cy="52" r="5" fill="$_ink"/><circle cx="38.6" cy="50.4" r="1.8" fill="#fff"/><circle cx="64.6" cy="50.4" r="1.8" fill="#fff"/><path d="M30 42 L41 45M70 42 L59 45" stroke="$_ink" stroke-width="2.6" stroke-linecap="round"/>',
    _ =>
      '<circle cx="37" cy="52" r="5.4" fill="$_ink"/><circle cx="63" cy="52" r="5.4" fill="$_ink"/><circle cx="38.8" cy="50.2" r="2" fill="#fff"/><circle cx="64.8" cy="50.2" r="2" fill="#fff"/>',
  };
  final mouth = switch (mood) {
    Mood.munch =>
      '<ellipse cx="50" cy="69" rx="6" ry="4.5" fill="#7a2b3d" stroke="$_ink" stroke-width="2.4"/><path d="M47 65 h6 v3 h-6z" fill="#fff"/>',
    Mood.worried =>
      '<path d="M45 68 Q50 64 55 68" fill="none" stroke="$_ink" stroke-width="2.4" stroke-linecap="round"/>',
    _ =>
      '<path d="M44.5 65 Q50 70 50 64.5 Q50 70 55.5 65" fill="none" stroke="$_ink" stroke-width="2.4" stroke-linecap="round"/>',
  };
  final cheek = mood == Mood.munch ? 'rx="11" ry="8"' : 'rx="7" ry="5"';
  return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100">'
      '<ellipse cx="50" cy="91" rx="31" ry="6" fill="#000" opacity=".14"/>'
      '<circle cx="26" cy="26" r="11.5" fill="#e98b3a" $_sw/><circle cx="26" cy="26" r="6" fill="#ff9cb5"/>'
      '<circle cx="74" cy="26" r="11.5" fill="#e98b3a" $_sw/><circle cx="74" cy="26" r="6" fill="#ff9cb5"/>'
      '<ellipse cx="50" cy="56" rx="39" ry="34" fill="#f7a54c" $_sw/>'
      '<path d="M50 24 Q46 34 50 42 Q54 34 50 24z" fill="#e98b3a"/>'
      '<ellipse cx="50" cy="67" rx="27" ry="21" fill="#fff4e0"/>'
      '$eyes'
      '<ellipse cx="27" cy="64" $cheek fill="#ff8fab" opacity=".75"/><ellipse cx="73" cy="64" $cheek fill="#ff8fab" opacity=".75"/>'
      '<ellipse cx="50" cy="60.5" rx="3.6" ry="2.6" fill="#ff5f87"/>'
      '$mouth'
      '<path d="M20 58 h-10M21 63 l-9 3M80 58 h10M79 63 l9 3" stroke="$_ink" stroke-width="1.6" stroke-linecap="round" opacity=".55"/>'
      '<ellipse cx="39" cy="85" rx="7" ry="5" fill="#ffd8c4" stroke="$_ink" stroke-width="2.6"/>'
      '<ellipse cx="61" cy="85" rx="7" ry="5" fill="#ffd8c4" stroke="$_ink" stroke-width="2.6"/>'
      '</svg>';
}

final Map<Mood, String> hamsterSvgs = {for (final m in Mood.values) m: hamsterSvg(m)};

const seedSvg =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100">'
    '<g transform="rotate(-18 50 50)">'
    '<path d="M50 14 C68 32 70 62 61 79 Q50 90 39 79 C30 62 32 32 50 14Z" fill="#3c3446" $_sw/>'
    '<path d="M50 20 C51 40 51 62 50 84" stroke="#f3ecd9" stroke-width="5" fill="none" stroke-linecap="round"/>'
    '<path d="M42 32 C38 48 38 64 42 78M58 32 C62 48 62 64 58 78" stroke="#f3ecd9" stroke-width="3.6" fill="none" stroke-linecap="round"/>'
    '<ellipse cx="44" cy="34" rx="3" ry="7" fill="#fff" opacity=".5"/>'
    '</g></svg>';

const pebbleSvg =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100">'
    '<ellipse cx="50" cy="86" rx="36" ry="7" fill="#000" opacity=".14"/>'
    '<path d="M18 62 Q12 36 34 24 Q52 14 70 22 Q90 32 86 58 Q84 82 56 84 Q24 86 18 62Z" fill="#a9a2c2" $_sw/>'
    '<path d="M30 40 Q38 28 52 28" stroke="#fff" stroke-width="5" fill="none" stroke-linecap="round" opacity=".55"/>'
    '<circle cx="62" cy="62" r="4" fill="#8c84a8"/><circle cx="44" cy="68" r="2.6" fill="#8c84a8"/>'
    '</svg>';

// ---- snacks, drawn lying horizontally ----

const _shadow1 = '<ellipse cx="50" cy="88" rx="34" ry="6" fill="#000" opacity=".14"/>';

const _blueberry =
    '$_shadow1'
    '<circle cx="50" cy="52" r="34" fill="#5468ff" $_sw/>'
    '<path d="M50 30 l5 7 8-2-3 8 7 5-8 2 1 8-7-5-6 6-2-8-8-1 5-6-5-7 8 0z" fill="#2c3497" opacity=".9"/>'
    '<ellipse cx="34" cy="40" rx="7" ry="10" fill="#fff" opacity=".45" transform="rotate(30 34 40)"/>';

const _strawberry =
    '$_shadow1'
    '<path d="M50 88 Q18 70 18 44 Q18 26 36 26 Q44 26 50 32 Q56 26 64 26 Q82 26 82 44 Q82 70 50 88Z" fill="#ff4766" $_sw/>'
    '<path d="M32 24 Q40 12 50 22 Q60 12 68 24 Q58 34 50 28 Q42 34 32 24Z" fill="#3fcf6b" $_sw/>'
    '<g fill="#ffe27a"><ellipse cx="36" cy="46" rx="2.2" ry="3.4"/><ellipse cx="52" cy="44" rx="2.2" ry="3.4"/><ellipse cx="66" cy="48" rx="2.2" ry="3.4"/><ellipse cx="42" cy="60" rx="2.2" ry="3.4"/><ellipse cx="58" cy="62" rx="2.2" ry="3.4"/><ellipse cx="50" cy="75" rx="2.2" ry="3.4"/></g>';

const _shadow2 = '<ellipse cx="100" cy="88" rx="84" ry="7" fill="#000" opacity=".14"/>';

const _carrot =
    '$_shadow2'
    '<path d="M14 38 Q4 24 10 16 Q22 22 30 36M18 52 Q2 52 2 40 Q16 36 30 46M20 62 Q6 74 14 82 Q26 74 32 60" fill="#3fcf6b" $_sw/>'
    '<path d="M32 30 Q46 22 70 26 L184 46 Q194 50 184 56 L70 76 Q46 80 32 70 Q24 50 32 30Z" fill="#ff8a2a" $_sw/>'
    '<path d="M70 38 l14 4M100 58 l16 -3M132 44 l12 3M58 62 l12 -3" stroke="#d9601a" stroke-width="3.6" stroke-linecap="round"/>'
    '<path d="M44 36 Q60 30 80 32" stroke="#fff" stroke-width="5" fill="none" stroke-linecap="round" opacity=".45"/>';

const _peapod =
    '$_shadow2'
    '<path d="M14 50 Q14 22 48 20 L150 20 Q188 20 190 46 Q190 80 150 80 L48 80 Q14 80 14 50Z" fill="#5fd36a" $_sw/>'
    '<g fill="#b4f59a" stroke="$_ink" stroke-width="2.6"><circle cx="50" cy="50" r="15"/><circle cx="84" cy="50" r="15"/><circle cx="118" cy="50" r="15"/><circle cx="152" cy="50" r="15"/></g>'
    '<g fill="#fff" opacity=".6"><circle cx="45" cy="45" r="4"/><circle cx="79" cy="45" r="4"/><circle cx="113" cy="45" r="4"/><circle cx="147" cy="45" r="4"/></g>'
    '<path d="M186 40 Q196 30 194 20" stroke="$_ink" stroke-width="3.5" fill="none" stroke-linecap="round"/>';

const _banana =
    '$_shadow2'
    '<path d="M14 40 Q20 34 26 38 Q100 84 176 34 Q184 30 188 38 Q190 46 182 52 Q100 106 20 52 Q10 46 14 40Z" fill="#ffd93b" $_sw/>'
    '<path d="M40 54 Q100 86 160 50" stroke="#e8b417" stroke-width="4" fill="none" stroke-linecap="round"/>'
    '<path d="M182 38 l12 -10" stroke="$_ink" stroke-width="7" stroke-linecap="round"/>'
    '<circle cx="18" cy="44" r="4" fill="$_ink"/>';

const _shadow3 = '<ellipse cx="150" cy="88" rx="134" ry="7" fill="#000" opacity=".14"/>';

String _cornKernels() {
  final b = StringBuffer('<g fill="#ffe680" stroke="#e8a81a" stroke-width="2">');
  for (var x = 78; x <= 262; x += 18) {
    for (final y in [34, 50, 66]) {
      b.write('<rect x="${x - 7}" y="${y - 6}" width="14" height="12" rx="5"/>');
    }
  }
  b.write('</g>');
  return b.toString();
}

final _corn =
    '$_shadow3'
    '<path d="M64 22 Q170 12 270 30 Q292 50 270 70 Q170 88 64 78 Z" fill="#ffcf2e" $_sw/>'
    '${_cornKernels()}'
    '<path d="M90 50 Q40 10 8 26 Q30 44 90 50Z" fill="#43c96b" $_sw/>'
    '<path d="M90 50 Q40 90 8 74 Q30 56 90 50Z" fill="#5fd36a" $_sw/>';

const _baguette =
    '$_shadow3'
    '<path d="M18 50 Q18 24 52 22 L250 22 Q284 24 284 50 Q284 76 250 78 L52 78 Q18 76 18 50Z" fill="#e9a94f" $_sw/>'
    '<path d="M70 34 Q84 50 76 64M120 32 Q136 50 126 66M172 32 Q188 50 178 66M224 34 Q238 50 230 64" stroke="#fde2a6" stroke-width="7" fill="none" stroke-linecap="round"/>'
    '<path d="M40 34 Q90 26 140 28" stroke="#fff" stroke-width="4" fill="none" stroke-linecap="round" opacity=".4"/>';

const _shadow4 = '<ellipse cx="100" cy="188" rx="84" ry="8" fill="#000" opacity=".14"/>';

const _cheese =
    '$_shadow4'
    '<path d="M16 60 L120 18 Q186 30 186 66 L186 168 Q186 182 172 182 L30 182 Q16 182 16 168Z" fill="#ffcc33" $_sw/>'
    '<path d="M16 60 L186 66" stroke="$_ink" stroke-width="3.5"/>'
    '<g fill="#e9a51c"><circle cx="60" cy="104" r="16"/><circle cx="130" cy="96" r="10"/><circle cx="150" cy="146" r="18"/><circle cx="80" cy="156" r="9"/><circle cx="112" cy="40" r="7"/><circle cx="66" cy="46" r="5"/></g>';

String _waffleGrid() {
  final b = StringBuffer('<g fill="#d98a2b">');
  for (var y = 36; y < 170; y += 34) {
    for (var x = 36; x < 170; x += 34) {
      b.write('<rect x="$x" y="$y" width="24" height="24" rx="5"/>');
    }
  }
  b.write('</g>');
  return b.toString();
}

final _waffle =
    '$_shadow4'
    '<rect x="16" y="16" width="168" height="168" rx="30" fill="#f6b75a" $_sw/>'
    '${_waffleGrid()}'
    '<path d="M58 30 Q50 40 60 44 Q74 46 74 36" fill="#fff6d8" stroke="$_ink" stroke-width="2.6"/>'
    '<rect x="62" y="22" width="14" height="10" rx="3" fill="#ffe36b" stroke="$_ink" stroke-width="2.4"/>';

/// Snack art for a w x h piece. [variant] picks among the drawings for that size.
String snackSvg(int w, int h, int variant) {
  final long = w > h ? w : h;
  final short = w > h ? h : w;
  String body;
  if (short == 2) {
    body = [_cheese, _waffle][variant % 2];
  } else if (long == 1) {
    body = [_blueberry, _strawberry][variant % 2];
  } else if (long == 2) {
    body = [_carrot, _peapod, _banana][variant % 3];
  } else {
    body = [_corn, _baguette][variant % 2];
  }
  final vw = w * 100, vh = h * 100;
  // Vertical pieces reuse the horizontal drawing, turned a quarter.
  // Their shadow is drawn upright, under the turned drawing.
  final g = h > w
      ? '<ellipse cx="50" cy="${vh - 10}" rx="30" ry="6" fill="#000" opacity=".14"/>'
            '<g transform="translate($vw 0) rotate(90)">${body.replaceFirst(RegExp(r'<ellipse[^>]*opacity="\.14"/>'), '')}</g>'
      : body;
  return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 $vw $vh">$g</svg>';
}

String snackName(int w, int h, int variant) {
  final long = w > h ? w : h;
  final short = w > h ? h : w;
  if (short == 2) return ['cheese', 'waffle'][variant % 2];
  if (long == 1) return ['blueberry', 'strawberry'][variant % 2];
  if (long == 2) return ['carrot', 'pea pod', 'banana'][variant % 3];
  return ['corn cob', 'baguette'][variant % 2];
}

class Svg extends StatelessWidget {
  final String svg;
  final double width, height;
  const Svg(this.svg, {super.key, required this.width, required this.height});
  @override
  Widget build(BuildContext context) =>
      SvgPicture.string(svg, width: width, height: height, excludeFromSemantics: true, fit: BoxFit.fill);
}

class Hamster extends StatelessWidget {
  final double size;
  final Mood mood;
  const Hamster({super.key, required this.size, this.mood = Mood.idle});
  @override
  Widget build(BuildContext context) => Svg(hamsterSvgs[mood]!, width: size, height: size);
}

const starSvg =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24">'
    '<path d="M12 2.5l2.9 6 6.6.8-4.9 4.5 1.3 6.5L12 17l-5.9 3.3 1.3-6.5-4.9-4.5 6.6-.8z" fill="#ffc93c" stroke="$_ink" stroke-width="1.6" stroke-linejoin="round"/></svg>';
const starOffSvg =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24">'
    '<path d="M12 2.5l2.9 6 6.6.8-4.9 4.5 1.3 6.5L12 17l-5.9 3.3 1.3-6.5-4.9-4.5 6.6-.8z" fill="#000" opacity=".16"/></svg>';

class Star extends StatelessWidget {
  final bool on;
  final double size;
  const Star(this.on, {super.key, this.size = 20});
  @override
  Widget build(BuildContext context) => Svg(on ? starSvg : starOffSvg, width: size, height: size);
}

/// Line icons (24x24), tinted to the theme.
const icons = <String, String>{
  'undo': '<path d="M9 14 4 9l5-5"/><path d="M4 9h10a6 6 0 0 1 0 12h-3"/>',
  'hint': '<path d="M9 18h6M10 22h4M12 2a7 7 0 0 0-4 12.7V16h8v-1.3A7 7 0 0 0 12 2z"/>',
  'menu': '<path d="M4 7h16M4 12h16M4 17h16"/>',
  'close': '<path d="M6 6l12 12M18 6 6 18"/>',
  'grid': '<rect x="3" y="3" width="7" height="7" rx="1.5"/><rect x="14" y="3" width="7" height="7" rx="1.5"/><rect x="3" y="14" width="7" height="7" rx="1.5"/><rect x="14" y="14" width="7" height="7" rx="1.5"/>',
  'restart': '<path d="M3 12a9 9 0 1 0 3-6.7L3 8"/><path d="M3 3v5h5"/>',
  'help': '<circle cx="12" cy="12" r="10"/><path d="M9.1 9a3 3 0 0 1 5.8 1c0 2-3 3-3 3M12 17h.01"/>',
  'stats': '<path d="M4 20V10M10 20V4M16 20v-7M22 20H2"/>',
  'sun': '<circle cx="12" cy="12" r="4"/><path d="M12 2v2M12 20v2M4.9 4.9l1.4 1.4M17.7 17.7l1.4 1.4M2 12h2M20 12h2M4.9 19.1l1.4-1.4M17.7 6.3l1.4-1.4"/>',
  'soundOn': '<path d="M11 5 6 9H3v6h3l5 4z" fill="#000"/><path d="M15.5 8.5a5 5 0 0 1 0 7M18.5 5.5a9 9 0 0 1 0 13"/>',
  'soundOff': '<path d="M11 5 6 9H3v6h3l5 4z" fill="#000"/><path d="m16 9 6 6M22 9l-6 6"/>',
  'arrow': '<path d="M5 12h14M13 6l6 6-6 6"/>',
};

class LineIcon extends StatelessWidget {
  final String name;
  final double size;
  final Color color;
  final double stroke;
  const LineIcon(this.name, {super.key, this.size = 22, required this.color, this.stroke = 2.4});
  @override
  Widget build(BuildContext context) => SvgPicture.string(
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#000" stroke-width="$stroke" stroke-linecap="round" stroke-linejoin="round">${icons[name]}</svg>',
    width: size,
    height: size,
    excludeFromSemantics: true,
    colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
  );
}
