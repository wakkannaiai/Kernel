import 'dart:math' as math;
import 'package:flutter/widgets.dart';

/// Luminance polarity axis orthogonal to mood, seed hue, and harmony.
enum UiColorPolarity { light, dark }

/// Hue harmony offset separating primary [accent] from secondary [accent2].
enum UiColorHarmony {
  monochrome(0.0),
  analogous(32.0),
  complementary(180.0),
  splitComplementary(150.0),
  triadic(120.0);

  const UiColorHarmony(this.offsetDeg);
  final double offsetDeg;
}

/// Ten mood presets mirrored 1:1 with `packages/core/src/ui-matrix/color-engine.ts`.
enum UiColorStyleId {
  monochromeNeutral,
  warmEditorial,
  nordicCool,
  morandiMuted,
  highKeyPastel,
  dopaminePop,
  earthBotanical,
  vintagePatina,
  obsidianGold,
  cyberNeon,
}

class _MoodRecipe {
  const _MoodRecipe({
    required this.defaultPolarity,
    required this.defaultSeedHue,
    required this.defaultHarmony,
    required this.neutralHueBias,
    required this.neutralChromaLight,
    required this.neutralChromaDark,
    required this.accentChromaLight,
    required this.accentLightnessLight,
    required this.accentChromaDark,
    required this.accentLightnessDark,
    required this.maxNeutralChroma,
    required this.maxAccentChroma,
    this.highContrastBorder = false,
  });

  final UiColorPolarity defaultPolarity;
  final double defaultSeedHue;
  final UiColorHarmony defaultHarmony;
  final double? neutralHueBias; // null => follow seedHue
  final double neutralChromaLight;
  final double neutralChromaDark;
  final double accentChromaLight;
  final double accentLightnessLight;
  final double accentChromaDark;
  final double accentLightnessDark;
  final double maxNeutralChroma;
  final double maxAccentChroma;
  final bool highContrastBorder;
}

const Map<UiColorStyleId, _MoodRecipe> _kMoodRecipes = {
  UiColorStyleId.monochromeNeutral: _MoodRecipe(
    defaultPolarity: UiColorPolarity.light,
    defaultSeedHue: 258,
    defaultHarmony: UiColorHarmony.monochrome,
    neutralHueBias: 252,
    neutralChromaLight: 0.004,
    neutralChromaDark: 0.006,
    accentChromaLight: 0.145,
    accentLightnessLight: 0.50,
    accentChromaDark: 0.135,
    accentLightnessDark: 0.70,
    maxNeutralChroma: 0.008,
    maxAccentChroma: 0.15,
  ),
  UiColorStyleId.warmEditorial: _MoodRecipe(
    defaultPolarity: UiColorPolarity.light,
    defaultSeedHue: 28,
    defaultHarmony: UiColorHarmony.analogous,
    neutralHueBias: 72,
    neutralChromaLight: 0.013,
    neutralChromaDark: 0.012,
    accentChromaLight: 0.125,
    accentLightnessLight: 0.48,
    accentChromaDark: 0.115,
    accentLightnessDark: 0.68,
    maxNeutralChroma: 0.016,
    maxAccentChroma: 0.13,
  ),
  UiColorStyleId.nordicCool: _MoodRecipe(
    defaultPolarity: UiColorPolarity.light,
    defaultSeedHue: 228,
    defaultHarmony: UiColorHarmony.analogous,
    neutralHueBias: 242,
    neutralChromaLight: 0.012,
    neutralChromaDark: 0.014,
    accentChromaLight: 0.125,
    accentLightnessLight: 0.48,
    accentChromaDark: 0.125,
    accentLightnessDark: 0.69,
    maxNeutralChroma: 0.016,
    maxAccentChroma: 0.14,
  ),
  UiColorStyleId.morandiMuted: _MoodRecipe(
    defaultPolarity: UiColorPolarity.light,
    defaultSeedHue: 158,
    defaultHarmony: UiColorHarmony.splitComplementary,
    neutralHueBias: 68,
    neutralChromaLight: 0.008,
    neutralChromaDark: 0.009,
    accentChromaLight: 0.060,
    accentLightnessLight: 0.50,
    accentChromaDark: 0.058,
    accentLightnessDark: 0.68,
    maxNeutralChroma: 0.012,
    maxAccentChroma: 0.065,
  ),
  UiColorStyleId.highKeyPastel: _MoodRecipe(
    defaultPolarity: UiColorPolarity.light,
    defaultSeedHue: 292,
    defaultHarmony: UiColorHarmony.analogous,
    neutralHueBias: null,
    neutralChromaLight: 0.012,
    neutralChromaDark: 0.014,
    accentChromaLight: 0.115,
    accentLightnessLight: 0.55,
    accentChromaDark: 0.115,
    accentLightnessDark: 0.74,
    maxNeutralChroma: 0.016,
    maxAccentChroma: 0.12,
  ),
  UiColorStyleId.dopaminePop: _MoodRecipe(
    defaultPolarity: UiColorPolarity.light,
    defaultSeedHue: 12,
    defaultHarmony: UiColorHarmony.complementary,
    neutralHueBias: 82,
    neutralChromaLight: 0.016,
    neutralChromaDark: 0.010,
    accentChromaLight: 0.210,
    accentLightnessLight: 0.56,
    accentChromaDark: 0.195,
    accentLightnessDark: 0.68,
    maxNeutralChroma: 0.020,
    maxAccentChroma: 0.22,
    highContrastBorder: true,
  ),
  UiColorStyleId.earthBotanical: _MoodRecipe(
    defaultPolarity: UiColorPolarity.light,
    defaultSeedHue: 142,
    defaultHarmony: UiColorHarmony.splitComplementary,
    neutralHueBias: 112,
    neutralChromaLight: 0.010,
    neutralChromaDark: 0.010,
    accentChromaLight: 0.090,
    accentLightnessLight: 0.45,
    accentChromaDark: 0.088,
    accentLightnessDark: 0.66,
    maxNeutralChroma: 0.014,
    maxAccentChroma: 0.095,
  ),
  UiColorStyleId.vintagePatina: _MoodRecipe(
    defaultPolarity: UiColorPolarity.dark,
    defaultSeedHue: 68,
    defaultHarmony: UiColorHarmony.splitComplementary,
    neutralHueBias: 64,
    neutralChromaLight: 0.012,
    neutralChromaDark: 0.012,
    accentChromaLight: 0.105,
    accentLightnessLight: 0.50,
    accentChromaDark: 0.105,
    accentLightnessDark: 0.68,
    maxNeutralChroma: 0.016,
    maxAccentChroma: 0.11,
  ),
  UiColorStyleId.obsidianGold: _MoodRecipe(
    defaultPolarity: UiColorPolarity.dark,
    defaultSeedHue: 78,
    defaultHarmony: UiColorHarmony.complementary,
    neutralHueBias: 262,
    neutralChromaLight: 0.008,
    neutralChromaDark: 0.012,
    accentChromaLight: 0.120,
    accentLightnessLight: 0.52,
    accentChromaDark: 0.125,
    accentLightnessDark: 0.72,
    maxNeutralChroma: 0.014,
    maxAccentChroma: 0.13,
  ),
  UiColorStyleId.cyberNeon: _MoodRecipe(
    defaultPolarity: UiColorPolarity.dark,
    defaultSeedHue: 186,
    defaultHarmony: UiColorHarmony.splitComplementary,
    neutralHueBias: 248,
    neutralChromaLight: 0.012,
    neutralChromaDark: 0.020,
    accentChromaLight: 0.180,
    accentLightnessLight: 0.50,
    accentChromaDark: 0.185,
    accentLightnessDark: 0.72,
    maxNeutralChroma: 0.024,
    maxAccentChroma: 0.20,
  ),
};

/// Dual-calibrated (WCAG 2.x + APCA-W3) OKLCH color palette synthesized from 4 orthogonal axes:
/// `UiColorStyleId (mood) × UiColorPolarity × seedHue × UiColorHarmony`.
class UiColorPalette {
  const UiColorPalette({
    required this.id,
    required this.polarity,
    required this.seedHue,
    required this.harmony,
    required this.canvas,
    required this.surface,
    required this.well,
    required this.ink,
    required this.inkSecondary,
    required this.muted,
    required this.accent,
    required this.accent2,
    required this.border,
    required this.outline,
    required this.success,
    required this.warning,
    required this.danger,
  });

  final UiColorStyleId id;
  final UiColorPolarity polarity;
  final double seedHue;
  final UiColorHarmony harmony;
  final Color canvas;
  final Color surface;
  final Color well;
  final Color ink;
  final Color inkSecondary;
  final Color muted;
  final Color accent;
  final Color accent2;
  final Color border;
  final Color outline;
  final Color success;
  final Color warning;
  final Color danger;

  bool get isDark => polarity == UiColorPolarity.dark;

  UiColorPalette withOverrides({
    UiColorPolarity? polarity,
    double? seedHue,
    UiColorHarmony? harmony,
  }) {
    return UiColorEngine.resolve(
      id,
      polarity: polarity ?? this.polarity,
      seedHue: seedHue ?? this.seedHue,
      harmony: harmony ?? this.harmony,
    );
  }
}

/// Pure-Dart OKLCH + APCA-W3 parametric color engine mirrored 1:1 with TS `color-engine.ts`.
/// Zero internal package imports to preserve strict DAG layering.
class UiColorEngine {
  static const double _safeDeltaL = 0.085;
  static const double _wcagAaMin = 4.5;
  static const double _wcagAaaMin = 7.0;
  static const double _apcaPrimaryMin = 75.0;
  static const double _apcaSecondaryMin = 60.0;

  static double _normalizeHue(double deg) {
    final double mod = deg % 360.0;
    return mod < 0 ? mod + 360.0 : mod;
  }

  static double _linearToSrgb(double c) {
    final double v = c.clamp(0.0, 1.0);
    return v <= 0.0031308
        ? 12.92 * v
        : 1.055 * math.pow(v, 1.0 / 2.4).toDouble() - 0.055;
  }

  static List<double> _oklchToLinearRgb(double lVal, double c, double hDeg) {
    final double rad = _normalizeHue(hDeg) * math.pi / 180.0;
    final double a = c * math.cos(rad);
    final double b = c * math.sin(rad);
    final double l_ = lVal + 0.3963377774 * a + 0.2158037573 * b;
    final double m_ = lVal - 0.1055613458 * a - 0.0638541728 * b;
    final double s_ = lVal - 0.0894841775 * a - 1.2914855480 * b;
    final double l = l_ * l_ * l_;
    final double m = m_ * m_ * m_;
    final double s = s_ * s_ * s_;
    return <double>[
      4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
      -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
      -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s,
    ];
  }

  static bool _inLinearGamut(List<double> rgb) {
    return rgb[0] >= 0.0 &&
        rgb[0] <= 1.0 &&
        rgb[1] >= 0.0 &&
        rgb[1] <= 1.0 &&
        rgb[2] >= 0.0 &&
        rgb[2] <= 1.0;
  }

  /// Converts perceptual OKLCH to a gamut-clamped sRGB [Color] via chroma binary search.
  static Color oklchToColor(double lVal, double chroma, double hDeg) {
    final double lClamped = lVal.clamp(0.0, 1.0);
    final double targetC = chroma < 0.0 ? 0.0 : chroma;
    List<double> rgb = _oklchToLinearRgb(lClamped, targetC, hDeg);
    if (!_inLinearGamut(rgb)) {
      double lo = 0.0;
      double hi = targetC;
      for (int i = 0; i < 14; i += 1) {
        final double mid = (lo + hi) * 0.5;
        if (_inLinearGamut(_oklchToLinearRgb(lClamped, mid, hDeg))) {
          lo = mid;
        } else {
          hi = mid;
        }
      }
      rgb = _oklchToLinearRgb(lClamped, lo, hDeg);
    }
    return Color.fromRGBO(
      (_linearToSrgb(rgb[0]).clamp(0.0, 1.0) * 255.0).round(),
      (_linearToSrgb(rgb[1]).clamp(0.0, 1.0) * 255.0).round(),
      (_linearToSrgb(rgb[2]).clamp(0.0, 1.0) * 255.0).round(),
      1.0,
    );
  }

  static double _wcagLinearize(double c) {
    if (c <= 0.03928) return c / 12.92;
    return math.pow((c + 0.055) / 1.055, 2.4).toDouble();
  }

  static double _wcagLuma(double r, double g, double b) {
    return 0.2126 * _wcagLinearize(r) +
        0.7152 * _wcagLinearize(g) +
        0.0722 * _wcagLinearize(b);
  }

  static double _wcagRatio(double l1, double l2) {
    return (math.max(l1, l2) + 0.05) / (math.min(l1, l2) + 0.05);
  }

  /// Worst-case WCAG 2.x contrast ratio across `bg ± deltaL`.
  static double worstCaseContrast(Color fg, Color bg, {double deltaL = _safeDeltaL}) {
    final double fgL = _wcagLuma(fg.r, fg.g, fg.b);
    final double peakL = _wcagLuma(
      (bg.r + deltaL).clamp(0.0, 1.0),
      (bg.g + deltaL).clamp(0.0, 1.0),
      (bg.b + deltaL).clamp(0.0, 1.0),
    );
    final double valleyL = _wcagLuma(
      (bg.r - deltaL).clamp(0.0, 1.0),
      (bg.g - deltaL).clamp(0.0, 1.0),
      (bg.b - deltaL).clamp(0.0, 1.0),
    );
    return math.min(_wcagRatio(fgL, peakL), _wcagRatio(fgL, valleyL));
  }

  static double _apcaLuma(double r, double g, double b) {
    final double y = 0.2126729 * math.pow(r.clamp(0.0, 1.0), 2.4).toDouble() +
        0.7151522 * math.pow(g.clamp(0.0, 1.0), 2.4).toDouble() +
        0.0721750 * math.pow(b.clamp(0.0, 1.0), 2.4).toDouble();
    return y > 0.022 ? y : y + math.pow(0.022 - y, 1.414).toDouble();
  }

  static double _apcaFromY(double yTxt, double yBg) {
    if ((yBg - yTxt).abs() < 0.0005) return 0.0;
    if (yBg > yTxt) {
      final double sapc = (math.pow(yBg, 0.56).toDouble() - math.pow(yTxt, 0.57).toDouble()) * 1.14;
      return sapc < 0.1 ? 0.0 : (sapc - 0.027) * 100.0;
    }
    final double sapc = (math.pow(yBg, 0.65).toDouble() - math.pow(yTxt, 0.62).toDouble()) * 1.14;
    return sapc > -0.1 ? 0.0 : (sapc + 0.027) * 100.0;
  }

  /// Signed APCA-W3 (0.0.98G-4g) perceptual lightness contrast `Lc`.
  static double apcaContrast(Color fg, Color bg) {
    return _apcaFromY(_apcaLuma(fg.r, fg.g, fg.b), _apcaLuma(bg.r, bg.g, bg.b));
  }

  /// Worst-case signed APCA `Lc` across `bg ± deltaL`.
  static double worstCaseApcaContrast(Color fg, Color bg, {double deltaL = _safeDeltaL}) {
    final double yTxt = _apcaLuma(fg.r, fg.g, fg.b);
    final double lcPeak = _apcaFromY(
      yTxt,
      _apcaLuma((bg.r + deltaL).clamp(0.0, 1.0), (bg.g + deltaL).clamp(0.0, 1.0), (bg.b + deltaL).clamp(0.0, 1.0)),
    );
    final double lcValley = _apcaFromY(
      yTxt,
      _apcaLuma((bg.r - deltaL).clamp(0.0, 1.0), (bg.g - deltaL).clamp(0.0, 1.0), (bg.b - deltaL).clamp(0.0, 1.0)),
    );
    return lcPeak.abs() <= lcValley.abs() ? lcPeak : lcValley;
  }

  static Color _calibrateInk(
    double neutralHue,
    double neutralChroma,
    double startL,
    Color bg,
    bool isDark,
    double minWcag,
    double minApcaAbs,
  ) {
    double l = startL;
    Color candidate = oklchToColor(l, neutralChroma, neutralHue);
    while (worstCaseContrast(candidate, bg) < minWcag ||
        worstCaseApcaContrast(candidate, bg).abs() < minApcaAbs) {
      final double next = isDark ? (l + 0.025).clamp(0.0, 0.995) : (l - 0.025).clamp(0.01, 1.0);
      if (next == l) break;
      l = next;
      candidate = oklchToColor(l, neutralChroma, neutralHue);
    }
    return candidate;
  }

  /// Resolves one of the 10 moods with optional orthogonal axis overrides.
  static UiColorPalette resolve(
    UiColorStyleId style, {
    UiColorPolarity? polarity,
    double? seedHue,
    UiColorHarmony? harmony,
  }) {
    final _MoodRecipe mood = _kMoodRecipes[style]!;
    final UiColorPolarity resolvedPolarity = polarity ?? mood.defaultPolarity;
    final bool isDark = resolvedPolarity == UiColorPolarity.dark;
    final double resolvedHue = _normalizeHue(seedHue ?? mood.defaultSeedHue);
    final UiColorHarmony resolvedHarmony = harmony ?? mood.defaultHarmony;
    final double neutralHue = mood.neutralHueBias ?? resolvedHue;
    final double nChroma = math.min(
      isDark ? mood.neutralChromaDark : mood.neutralChromaLight,
      mood.maxNeutralChroma,
    );

    final Color canvas = oklchToColor(isDark ? 0.180 : 0.962, nChroma, neutralHue);
    final Color surface = oklchToColor(
      isDark ? 0.225 : 0.992,
      isDark ? nChroma : math.min(nChroma, 0.008),
      neutralHue,
    );
    final Color well = oklchToColor(isDark ? 0.145 : 0.930, nChroma, neutralHue);
    final double borderL = isDark
        ? (mood.highContrastBorder ? 0.86 : 0.35)
        : (mood.highContrastBorder ? 0.22 : 0.855);
    final Color border = oklchToColor(
      borderL,
      math.min(nChroma * 1.15, mood.maxNeutralChroma),
      neutralHue,
    );

    final double outlineHue = style == UiColorStyleId.monochromeNeutral ? neutralHue : resolvedHue;
    final double outlineChroma = (mood.maxAccentChroma * 0.35).clamp(0.015, 0.065);
    final double outlineL = isDark
        ? (mood.highContrastBorder ? 0.84 : 0.56)
        : (mood.highContrastBorder ? 0.20 : 0.44);
    final Color outline = oklchToColor(outlineL, outlineChroma, outlineHue);

    final Color ink = _calibrateInk(
      neutralHue,
      math.min(nChroma, 0.012),
      isDark ? 0.955 : 0.185,
      surface,
      isDark,
      _wcagAaaMin,
      _apcaPrimaryMin,
    );
    final Color inkSecondary = _calibrateInk(
      neutralHue,
      math.min(nChroma * 1.1, 0.016),
      isDark ? 0.80 : 0.40,
      surface,
      isDark,
      _wcagAaMin,
      _apcaSecondaryMin,
    );
    final Color muted = oklchToColor(
      isDark ? 0.64 : 0.54,
      math.min(nChroma, 0.014),
      neutralHue,
    );

    final double aChroma = math.min(
      isDark ? mood.accentChromaDark : mood.accentChromaLight,
      mood.maxAccentChroma,
    );
    final double aL = isDark ? mood.accentLightnessDark : mood.accentLightnessLight;
    final Color accent = oklchToColor(aL, aChroma, resolvedHue);
    final double accent2Hue = _normalizeHue(resolvedHue + resolvedHarmony.offsetDeg);
    final double accent2Chroma = resolvedHarmony == UiColorHarmony.monochrome
        ? (aChroma * 0.45).clamp(0.015, aChroma)
        : (aChroma * 0.88).clamp(0.02, mood.maxAccentChroma);
    final double accent2L = resolvedHarmony == UiColorHarmony.monochrome
        ? (aL + (isDark ? -0.14 : -0.10)).clamp(0.28, 0.82)
        : (aL + (isDark ? 0.03 : -0.02)).clamp(0.28, 0.82);
    final Color accent2 = oklchToColor(accent2L, accent2Chroma, accent2Hue);

    return UiColorPalette(
      id: style,
      polarity: resolvedPolarity,
      seedHue: resolvedHue,
      harmony: resolvedHarmony,
      canvas: canvas,
      surface: surface,
      well: well,
      ink: ink,
      inkSecondary: inkSecondary,
      muted: muted,
      accent: accent,
      accent2: accent2,
      border: border,
      outline: outline,
      success: oklchToColor(isDark ? 0.72 : 0.48, isDark ? 0.14 : 0.13, 148),
      warning: oklchToColor(isDark ? 0.78 : 0.58, isDark ? 0.14 : 0.14, 78),
      danger: oklchToColor(isDark ? 0.68 : 0.50, isDark ? 0.17 : 0.17, 25),
    );
  }
}
