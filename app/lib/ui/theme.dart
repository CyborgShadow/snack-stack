import 'package:flutter/widgets.dart';

/// Snack Stack colors, in light and dark versions.
class Pal {
  final Color bg, ink, soft, surf, panel, line, cloud, tray, cell, rim;
  const Pal(this.bg, this.ink, this.soft, this.surf, this.panel, this.line, this.cloud, this.tray, this.cell, this.rim);
  static const light = Pal(
    Color(0xFF7ED9BF), // mint
    Color(0xFF2A1442),
    Color(0xFF3F4F6B),
    Color(0xFFFFFAF2),
    Color(0xFFFFF6E6),
    Color(0xFF2A1442),
    Color(0x73FFFFFF),
    Color(0xFFF2CD8F), // wood shavings
    Color(0xFFFBE3B6),
    Color(0xFF2A1442),
  );
  static const dark = Pal(
    Color(0xFF0F2530),
    Color(0xFFFFF1E0),
    Color(0xFFB7DCD1),
    Color(0xFF1E3E4B),
    Color(0xFF17323D),
    Color(0xFF7ED9BF),
    Color(0x0FFFF1E0),
    Color(0xFFB58552),
    Color(0xFFE0B57C),
    Color(0xFF07161C),
  );
  static Pal of(BuildContext c) => MediaQuery.platformBrightnessOf(c) == Brightness.dark ? dark : light;
}

const accent = Color(0xFFFF3D7F);
const sunflower = Color(0xFFFFC93C);
const plum = Color(0xFF2A1442);

TextStyle fredoka(double size, Color color, {double weight = 600, double height = 1.15}) => TextStyle(
  fontFamily: 'Fredoka',
  fontSize: size,
  color: color,
  height: height,
  fontVariations: [FontVariation('wght', weight)],
);

TextStyle nunito(double size, Color color, {double weight = 700, double height = 1.4}) => TextStyle(
  fontFamily: 'Nunito',
  fontSize: size,
  color: color,
  height: height,
  fontVariations: [FontVariation('wght', weight)],
);
