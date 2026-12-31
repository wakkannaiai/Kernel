import 'package:flutter/widgets.dart';

/// Standard 7-stop rainbow spectrum used for hue gradient slider bars.
const List<Color> kSvgHueSpectrumColors = [
  Color(0xFFFF0000),
  Color(0xFFFFFF00),
  Color(0xFF00FF00),
  Color(0xFF00FFFF),
  Color(0xFF0000FF),
  Color(0xFFFF00FF),
  Color(0xFFFF0000),
];

/// Extracts integer 8-bit RGB channels (`0..255`) from a Flutter [Color].
({int r, int g, int b}) svgColorToRgb(Color color) {
  return (
    r: (color.r * 255.0).round().clamp(0, 255),
    g: (color.g * 255.0).round().clamp(0, 255),
    b: (color.b * 255.0).round().clamp(0, 255),
  );
}

/// Converts integer 8-bit RGB channels (`0..255`) to an [HSLColor].
HSLColor svgRgbToHsl(int r, int g, int b) {
  return HSLColor.fromColor(
    Color.fromARGB(255, r.clamp(0, 255), g.clamp(0, 255), b.clamp(0, 255)),
  );
}

/// Formats a Flutter [Color] as an uppercase `#RRGGBB` hex string.
String svgColorToHex(Color color) {
  final rgb = svgColorToRgb(color);
  final String rh = rgb.r.toRadixString(16).padLeft(2, '0');
  final String gh = rgb.g.toRadixString(16).padLeft(2, '0');
  final String bh = rgb.b.toRadixString(16).padLeft(2, '0');
  return '#$rh$gh$bh'.toUpperCase();
}

/// Parses a 6-digit hex color string (with or without leading `#`) to [HSLColor].
/// Returns `null` when the input is not a valid 6-digit hex code.
HSLColor? parseSvgHexToHsl(String raw) {
  final String clean = raw.trim().replaceFirst('#', '');
  if (clean.length != 6) return null;
  final int? value = int.tryParse(clean, radix: 16);
  if (value == null) return null;
  return HSLColor.fromColor(Color(0xFF000000 | value));
}

/// Formats a Flutter [Color] as `RGB(r, g, b)`.
String formatSvgRgb(Color color) {
  final rgb = svgColorToRgb(color);
  return 'RGB(${rgb.r}, ${rgb.g}, ${rgb.b})';
}

/// Formats an [HSLColor] as `HSL(h°, s%, l%)`.
String formatSvgHsl(HSLColor hsl) {
  return 'HSL(${hsl.hue.round()}°, ${(hsl.saturation * 100).round()}%, ${(hsl.lightness * 100).round()}%)';
}
