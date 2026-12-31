import 'package:fluent_ui/fluent_ui.dart';

import 'kernel_material.dart';

part 'default_flat_skin.dart';

/// Abstract surface contour hint allowing skins (e.g. game HUD skins) to swap
/// geometry without coupling `flutter_fluent_studio_kit` to custom clippers.
enum StudioSurfaceShape {
  rounded,
  chamfered,
  skewed,
  pixelStepped,
  ornate,
}

/// Semantic color tokens consumed by `flutter_fluent_studio_kit` and any
/// concrete [StudioSkin] adapter (zero shader, texture, or SVG coupling).
class StudioSkinPalette {
  const StudioSkinPalette({
    required this.isDark,
    required this.canvas,
    required this.surface,
    required this.wellSurface,
    required this.border,
    required this.ink,
    Color? inkSecondary,
    required this.muted,
    required this.accent,
    required this.positive,
    required this.warning,
    required this.danger,
  }) : _inkSecondary = inkSecondary;

  final bool isDark;
  final Color canvas;
  final Color surface;
  final Color wellSurface;
  final Color border;
  final Color ink;
  final Color? _inkSecondary;
  final Color muted;
  final Color accent;
  final Color positive;
  final Color warning;
  final Color danger;

  /// High-contrast secondary readable ink for field labels, descriptions, and unselected tabs.
  Color get inkSecondary => _inkSecondary ?? Color.lerp(ink, muted, 0.35)!;

  static const StudioSkinPalette light = StudioSkinPalette(
    isDark: false,
    canvas: Color(0xFFF3F3F3),
    surface: Color(0xFFFFFFFF),
    wellSurface: Color(0xFFECEAE6),
    border: Color(0xFFE0DDD6),
    ink: Color(0xFF1A1714),
    inkSecondary: Color(0xFF2B2621),
    muted: Color(0xFF4F4840),
    accent: Color(0xFF0F62FE),
    positive: Color(0xFF0E8A5F),
    warning: Color(0xFFB46206),
    danger: Color(0xFFC81E45),
  );

  static const StudioSkinPalette dark = StudioSkinPalette(
    isDark: true,
    canvas: Color(0xFF11141B),
    surface: Color(0xFF181D27),
    wellSurface: Color(0xFF12161F),
    border: Color(0xFF2E3749),
    ink: Color(0xFFF3F6FC),
    inkSecondary: Color(0xFFDCE4F2),
    muted: Color(0xFFB4C0D4),
    accent: Color(0xFF60CDFF),
    positive: Color(0xFF34D399),
    warning: Color(0xFFFBBF24),
    danger: Color(0xFFFB7185),
  );

  factory StudioSkinPalette.fromBrightness(Brightness brightness) =>
      brightness == Brightness.dark ? dark : light;
}

/// Optional surface-level tactile texture configuration delegated to [StudioSkin].
class StudioSurfaceTextureSpec {
  const StudioSurfaceTextureSpec({
    required this.patternId,
    this.strength = 0.04,
    this.useRelief = false,
    this.tileScale = 1.0,
    this.opacity = 1.0,
  });

  final String patternId;
  final double strength;
  final bool useRelief;
  final double tileScale;
  final double opacity;
}

class StudioCardSpec {
  const StudioCardSpec({
    this.radius = 10.0,
    this.shape,
    this.padding = const EdgeInsets.all(16),
    this.backgroundColor,
    this.borderColor,
    this.borderWidth = 1.0,
    this.accentColor,
    this.selected = false,
    this.beamHighlight = false,
    this.cornerOrnament = false,
    this.glassBanner = false,
    this.elevated = true,
    this.isBadge = false,
    this.ignoreDefaultMaterial = false,
    this.texture,
    this.material,
  });

  final double radius;
  final StudioSurfaceShape? shape;
  final EdgeInsetsGeometry padding;
  final Color? backgroundColor;
  final Color? borderColor;
  final double borderWidth;
  final Color? accentColor;
  final bool selected;
  final bool beamHighlight;
  final bool cornerOrnament;
  final bool glassBanner;
  final bool elevated;
  final bool isBadge;
  final bool ignoreDefaultMaterial;
  final StudioSurfaceTextureSpec? texture;
  final IMaterial? material;
}

/// Per-slot opt-in switches letting themes enable shaders or backdrop textures
/// only where they add visual value (e.g. clean flat inputs on editorial paper).
class StudioSurfaceMaterialConfig {
  const StudioSurfaceMaterialConfig({
    this.shaderCards = true,
    this.shaderWells = false,
    this.shaderInputs = false,
    this.shaderControls = false,
    this.shaderPrimary = true,
    this.backdropTexture = true,
    this.textureCards = false,
    this.textureWells = false,
    this.textureInputs = false,
    this.textureControls = false,
    this.texturePrimary = false,
    this.defaultSurfaceTexture,
  });

  final bool shaderCards;
  final bool shaderWells;
  final bool shaderInputs;
  final bool shaderControls;
  final bool shaderPrimary;
  final bool backdropTexture;
  final bool textureCards;
  final bool textureWells;
  final bool textureInputs;
  final bool textureControls;
  final bool texturePrimary;
  final StudioSurfaceTextureSpec? defaultSurfaceTexture;
}

class StudioWellSpec {
  const StudioWellSpec({
    this.radius = 8.0,
    this.shape,
    this.padding = const EdgeInsets.all(12),
    this.backgroundColor,
    this.borderColor,
    this.accentColor,
    this.depth = 1.0,
    this.isInput = false,
    this.texture,
    this.material,
  });

  final double radius;
  final StudioSurfaceShape? shape;
  final EdgeInsetsGeometry padding;
  final Color? backgroundColor;
  final Color? borderColor;
  final Color? accentColor;
  final double depth;
  final bool isInput;
  final StudioSurfaceTextureSpec? texture;
  final IMaterial? material;
}

class StudioControlSpec {
  const StudioControlSpec({
    this.radius = 7.0,
    this.shape,
    this.bevelWidth = 9.0,
    this.baseColor,
    this.accentColor,
    this.hovered = false,
    this.pressed = false,
    this.disabled = false,
    this.outlined = false,
    this.selected = false,
    this.hoverOnlySurface = false,
    this.texture,
  });

  final double radius;
  final StudioSurfaceShape? shape;
  final double bevelWidth;
  final Color? baseColor;
  final Color? accentColor;
  final bool hovered;
  final bool pressed;
  final bool disabled;
  final bool outlined;
  final bool selected;
  final bool hoverOnlySurface;
  final StudioSurfaceTextureSpec? texture;
}

class StudioPrimarySpec {
  const StudioPrimarySpec({
    this.radius = 7.0,
    this.shape,
    this.tint,
    this.hovered = false,
    this.pressed = false,
    this.disabled = false,
    this.texture,
  });

  final double radius;
  final StudioSurfaceShape? shape;
  final Color? tint;
  final bool hovered;
  final bool pressed;
  final bool disabled;
  final StudioSurfaceTextureSpec? texture;
}

class StudioSwitchSpec {
  const StudioSwitchSpec({
    required this.checked,
    required this.enabled,
    this.hovered = false,
    this.pressed = false,
    this.width = 50.0,
    this.height = 24.0,
  });

  final bool checked;
  final bool enabled;
  final bool hovered;
  final bool pressed;
  final double width;
  final double height;
}

enum StudioIndicatorShape { checkbox, radio }

class StudioIndicatorSpec {
  const StudioIndicatorSpec({
    required this.shape,
    required this.active,
    this.indeterminate = false,
    this.hovered = false,
    this.pressed = false,
    this.disabled = false,
    this.size = 20.0,
    this.accentColor,
  });

  final StudioIndicatorShape shape;
  final bool active;
  final bool indeterminate;
  final bool hovered;
  final bool pressed;
  final bool disabled;
  final double size;
  final Color? accentColor;
}

class StudioDividerSpec {
  const StudioDividerSpec({
    this.direction = Axis.horizontal,
    this.ornamentIndex,
    this.thickness = 1.0,
    this.size,
    this.margin,
    this.accentColor,
  });

  final Axis direction;
  final int? ornamentIndex;
  final double thickness;
  final double? size;
  final EdgeInsetsGeometry? margin;
  final Color? accentColor;
}

class StudioChromeSpec {
  const StudioChromeSpec({
    this.surfaceColor,
    this.border,
    this.padding,
    this.width,
    this.blurSigma = 12.0,
  });

  final Color? surfaceColor;
  final Border? border;
  final EdgeInsetsGeometry? padding;
  final double? width;
  final double blurSigma;
}

/// Abstract ambient wash mode decoupled from concrete texture/shader engines.
enum StudioAmbientKind {
  none,
  mica,
  aurora,
}

/// Specification for rendering an emblem/seal slot via [StudioSkin].
class StudioEmblemSpec {
  const StudioEmblemSpec({
    this.emblemId = 'default',
    this.size = 32.0,
    this.accentColor,
  });

  final String emblemId;
  final double size;
  final Color? accentColor;
}

/// Specification for rendering a textured/ambient backdrop slot via [StudioSkin].
class StudioBackdropSpec {
  const StudioBackdropSpec({
    required this.patternId,
    required this.baseColor,
    this.ambientKind = StudioAmbientKind.mica,
    this.strength = 0.06,
    this.useRelief = true,
  });

  final String patternId;
  final Color baseColor;
  final StudioAmbientKind ambientKind;
  final double strength;
  final bool useRelief;
}

/// Full orthogonal [IMaterial] rendering specification passed across the DIP boundary.
class StudioMaterialRenderSpec {
  const StudioMaterialRenderSpec({
    required this.material,
    this.radius = 10.0,
    this.padding = const EdgeInsets.all(16),
    this.backgroundColor,
    this.borderColor,
    this.accentColor,
    this.borderWidth = 1.0,
    this.elevated = false,
    this.suppressInnerBorder = false,
    this.suppressInnerPadding = false,
    this.ignoreDefaultMaterial = false,
  });

  final IMaterial material;
  final double radius;
  final EdgeInsetsGeometry padding;
  final Color? backgroundColor;
  final Color? borderColor;
  final Color? accentColor;
  final double borderWidth;
  final bool elevated;
  final bool suppressInnerBorder;
  final bool suppressInnerPadding;
  final bool ignoreDefaultMaterial;
}

/// Optional ISP interface implemented by rich skins capable of rendering full [IMaterial]
/// compositions (explicit shaders, multi-slot textures, art-style dispatch, and physical props).
abstract interface class StudioMaterialRenderer {
  Widget buildMaterialSurface(
    BuildContext context,
    StudioMaterialRenderSpec spec,
    Widget child,
  );
}

/// Abstract surface rendering contract (DIP boundary).
/// Concrete shader, SVG, texture, or flat skins implement this interface.
abstract interface class StudioSkin {
  StudioSkinPalette get palette;
  StudioSurfaceShape get defaultShape;
  bool get primaryPrefersLightInk;
  bool get controlUsesPaletteInk;

  Widget buildCardSurface(BuildContext context, StudioCardSpec spec, Widget child);
  Widget buildWellSurface(BuildContext context, StudioWellSpec spec, Widget child);
  Widget buildControlSurface(BuildContext context, StudioControlSpec spec, Widget child);
  Widget buildPrimarySurface(BuildContext context, StudioPrimarySpec spec, Widget child);
  Widget buildSwitchVisual(BuildContext context, StudioSwitchSpec spec);
  Widget buildIndicatorVisual(BuildContext context, StudioIndicatorSpec spec);
  Widget buildDivider(BuildContext context, StudioDividerSpec spec);
  Widget buildChromeBar(BuildContext context, StudioChromeSpec spec, Widget child);
  Widget buildEmblem(BuildContext context, StudioEmblemSpec spec);
  Widget buildBackdrop(BuildContext context, StudioBackdropSpec spec, Widget child);
}

/// Injects an active [StudioSkin] down the widget tree without coupling controls
/// to any concrete rendering engine.
class StudioSkinScope extends InheritedWidget {
  const StudioSkinScope({
    super.key,
    required this.skin,
    required super.child,
  });

  final StudioSkin skin;

  static StudioSkin of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<StudioSkinScope>();
    if (scope != null) return scope.skin;
    final brightness =
        FluentTheme.maybeOf(context)?.brightness ?? Brightness.light;
    return _DefaultFlatSkin(StudioSkinPalette.fromBrightness(brightness));
  }

  @override
  bool updateShouldNotify(StudioSkinScope oldWidget) => oldWidget.skin != skin;
}
