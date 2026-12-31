import 'package:flutter/widgets.dart';
import 'ui_color_engine.dart';

/// Theme palette tokens consumed by all UI shader widgets without depending
/// on `material_ui` or `fluent_ui`.
class ShaderKitPalette {
  const ShaderKitPalette({
    required this.isDark,
    required this.micaCanvas,
    required this.surfaceCard,
    required this.borderSubtle,
    required this.accent,
    required this.emerald,
    this.cardSurfaceStyle = 1,
    Color? wellSurface,
    Color? ink,
    Color? inkSecondary,
    Color? muted,
    Color? accentSecondary,
    Color? outline,
  })  : _wellSurface = wellSurface,
        _ink = ink,
        _inkSecondary = inkSecondary,
        _muted = muted,
        _accentSecondary = accentSecondary,
        _outline = outline;

  final bool isDark;
  final Color micaCanvas;
  final Color surfaceCard;
  final Color borderSubtle;
  final Color accent;
  final Color emerald;
  final Color? _wellSurface;
  final Color? _ink;
  final Color? _inkSecondary;
  final Color? _muted;
  final Color? _accentSecondary;
  final Color? _outline;

  /// Interior micro-surface finish for `SpecularSurfaceCard`:
  /// `0` clean, `1` fine paper/linen weave, `2` obsidian anodized satin,
  /// `3` technical blueprint micro-dot.
  final int cardSurfaceStyle;

  Color get wellSurface =>
      _wellSurface ?? (isDark ? const Color(0xFF141414) : const Color(0xFFEDEDED));
  Color get ink =>
      _ink ?? (isDark ? const Color(0xFFF3F4F6) : const Color(0xFF17191C));
  Color get inkSecondary =>
      _inkSecondary ?? (isDark ? const Color(0xFFC2C7D0) : const Color(0xFF474D56));
  Color get muted =>
      _muted ?? (isDark ? const Color(0xFF8C939E) : const Color(0xFF6B727D));
  Color get accentSecondary => _accentSecondary ?? emerald;
  Color get outline =>
      _outline ?? Color.lerp(borderSubtle, ink, isDark ? 0.35 : 0.45)!;

  /// Builds a [ShaderKitPalette] directly from a decoupled [UiColorPalette].
  factory ShaderKitPalette.fromUiPalette(
    UiColorPalette palette, {
    int? cardSurfaceStyle,
  }) {
    return ShaderKitPalette(
      isDark: palette.isDark,
      micaCanvas: palette.canvas,
      surfaceCard: palette.surface,
      borderSubtle: palette.border,
      accent: palette.accent,
      emerald: palette.success,
      cardSurfaceStyle: cardSurfaceStyle ?? (palette.isDark ? 2 : 1),
      wellSurface: palette.well,
      ink: palette.ink,
      inkSecondary: palette.inkSecondary,
      muted: palette.muted,
      accentSecondary: palette.accent2,
      outline: palette.outline,
    );
  }

  /// Resolves one of the 10 color styles with optional polarity, seed hue, and harmony overrides.
  factory ShaderKitPalette.fromColorStyle(
    UiColorStyleId style, {
    UiColorPolarity? polarity,
    double? seedHue,
    UiColorHarmony? harmony,
    int? cardSurfaceStyle,
  }) {
    return ShaderKitPalette.fromUiPalette(
      UiColorEngine.resolve(
        style,
        polarity: polarity,
        seedHue: seedHue,
        harmony: harmony,
      ),
      cardSurfaceStyle: cardSurfaceStyle,
    );
  }

  static const ShaderKitPalette light = ShaderKitPalette(
    isDark: false,
    micaCanvas: Color(0xFFF3F3F3),
    surfaceCard: Color(0xFFFFFFFF),
    borderSubtle: Color(0xFFECECEC),
    accent: Color(0xFF0F62FE),
    emerald: Color(0xFF0E8A5F),
    cardSurfaceStyle: 1,
  );

  static const ShaderKitPalette dark = ShaderKitPalette(
    isDark: true,
    micaCanvas: Color(0xFF202020),
    surfaceCard: Color(0xFF2B2B2B),
    borderSubtle: Color(0xFF333333),
    accent: Color(0xFF60CDFF),
    emerald: Color(0xFF34D399),
    cardSurfaceStyle: 2,
  );

  static ShaderKitPalette of(BuildContext context) {
    final ShaderKitTheme? theme =
        context.dependOnInheritedWidgetOfExactType<ShaderKitTheme>();
    if (theme != null) return theme.palette;
    final Brightness brightness =
        MediaQuery.maybePlatformBrightnessOf(context) ?? Brightness.light;
    return brightness == Brightness.dark ? dark : light;
  }
}

/// Optional inherited theme wrapper overriding default light/dark shader colors.
class ShaderKitTheme extends InheritedWidget {
  const ShaderKitTheme({
    super.key,
    required this.palette,
    required super.child,
  });

  final ShaderKitPalette palette;

  static ShaderKitPalette? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<ShaderKitTheme>()?.palette;
  }

  static ShaderKitPalette of(BuildContext context) => ShaderKitPalette.of(context);

  @override
  bool updateShouldNotify(ShaderKitTheme oldWidget) =>
      oldWidget.palette != palette;
}

/// Convenience bridge converting a decoupled [UiColorPalette] into a [ShaderKitPalette]
/// without introducing a reverse import from `ui_color_engine.dart`.
extension UiColorPaletteShaderExt on UiColorPalette {
  ShaderKitPalette toShaderPalette({int? cardSurfaceStyle}) {
    return ShaderKitPalette.fromUiPalette(
      this,
      cardSurfaceStyle: cardSurfaceStyle,
    );
  }
}

BoxDecoration shaderKitCardDecoration(
  ShaderKitPalette p, {
  Color? surfaceColor,
  Color? borderColor,
  double borderWidth = 1.0,
  double radius = 8,
  bool elevated = true,
}) {
  final Color resolvedBorder = borderColor ?? p.borderSubtle;
  return BoxDecoration(
    color: surfaceColor ?? p.surfaceCard,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: resolvedBorder, width: borderWidth),
    boxShadow: elevated
        ? [
            BoxShadow(
              color: Color(p.isDark ? 0x33000000 : 0x0A000000),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
            BoxShadow(
              color: Color(p.isDark ? 0x22000000 : 0x05000000),
              blurRadius: 2,
              offset: const Offset(0, 1),
            ),
          ]
        : null,
  );
}
