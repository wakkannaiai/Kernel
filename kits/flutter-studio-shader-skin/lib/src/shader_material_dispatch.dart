import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_fluent_studio_kit/flutter_fluent_studio_kit.dart';
import 'package:flutter_shader_kit/flutter_shader_kit.dart';
import 'package:flutter_svg_kit/flutter_svg_kit.dart';
import 'package:flutter_texture_kit/flutter_texture_kit.dart';

import 'shader_control_surfaces.dart';
import 'shader_surface_texture.dart';

/// Maps a semantic `svgFinish` token onto `SvgMaterialFinish`.
SvgMaterialFinish resolveSvgFinishToken(String? token, SvgMaterialFinish fallback) {
  if (token == null || token.isEmpty) return fallback;
  return switch (normalizeShaderKey(token)) {
    'flat' => SvgMaterialFinish.flat,
    'goldfoil' => SvgMaterialFinish.goldFoil,
    'iridescence' => SvgMaterialFinish.iridescence,
    'custommetallic' => SvgMaterialFinish.customMetallic,
    'aurorafoil' => SvgMaterialFinish.auroraFoil,
    _ => fallback,
  };
}

/// Resolves a corner ornament SVG master by id from `kCornerOrnaments`.
SvgOrnamentSpec resolveCornerOrnamentById(String textureId) {
  final target = normalizeShaderKey(textureId);
  for (final item in kCornerOrnaments) {
    if (normalizeShaderKey(item.id) == target) return item;
  }
  return kCornerOrnaments[1];
}

/// Normalizes `snake_case`, `kebab-case`, and `camelCase` identifiers to lowercase compact keys.
String normalizeShaderKey(String raw) =>
    raw.replaceAll(RegExp(r'[\s_-]+'), '').toLowerCase();

double? _numUniform(Map<String, Object?> uniforms, String key) {
  final v = uniforms[key];
  return (v is num && v.isFinite) ? v.toDouble() : null;
}

TactileTextureSpec _resolvePatternById(String patternId) => kAllPatterns.firstWhere(
      (item) => item.id == patternId,
      orElse: () => kAllPatterns.first,
    );

Widget _buildFlatCard(
  StudioSkinPalette palette, {
  required double radius,
  required EdgeInsetsGeometry padding,
  required Color? backgroundColor,
  required Color? borderColor,
  required double borderWidth,
  required bool elevated,
  required Widget child,
}) {
  return Container(
    padding: padding,
    decoration: BoxDecoration(
      color: backgroundColor ?? palette.surface,
      borderRadius: BorderRadius.circular(radius),
      border: borderWidth > 0
          ? Border.all(color: borderColor ?? palette.border, width: borderWidth)
          : null,
      boxShadow: elevated
          ? <BoxShadow>[
              BoxShadow(
                color: Color(palette.isDark ? 0x30000000 : 0x0C000000),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ]
          : null,
    ),
    child: child,
  );
}

Widget _buildFrostedContainer({
  required StudioSkinPalette palette,
  required double radius,
  required EdgeInsetsGeometry padding,
  required Color? backgroundColor,
  required Color? borderColor,
  required double borderWidth,
  required double blurRadius,
  required double frostGrain,
  required Widget child,
}) {
  final base = backgroundColor ?? palette.surface;
  return FrostedAcrylicSurface(
    radius: radius,
    blurRadius: blurRadius,
    frostGrain: frostGrain,
    tintColor: base,
    child: Container(
      padding: padding,
      decoration: BoxDecoration(
        color: base.withValues(alpha: palette.isDark ? 0.58 : 0.64),
        borderRadius: BorderRadius.circular(radius),
        border: borderWidth > 0
            ? Border.all(color: borderColor ?? palette.border, width: borderWidth)
            : null,
      ),
      child: child,
    ),
  );
}

/// Dispatches an explicit [IShader] descriptor to its concrete `flutter_shader_kit` surface.
/// Returns `null` when [shader.shaderId] is unrecognized so callers fall back gracefully.
Widget? buildExplicitShaderSurface({
  required IShader shader,
  required StudioSkinPalette palette,
  required double radius,
  required EdgeInsetsGeometry padding,
  required Color? backgroundColor,
  required Color? borderColor,
  required Color? accentColor,
  required double borderWidth,
  required bool elevated,
  required int cardSurfaceStyle,
  double? blurSigma,
  required Widget child,
}) {
  final key = normalizeShaderKey(shader.shaderId);
  final u = shader.uniforms;
  final accent = accentColor ?? palette.accent;
  final outline = borderColor;

  switch (key) {
    case 'flat':
    case 'none':
      return _buildFlatCard(
        palette,
        radius: radius,
        padding: padding,
        backgroundColor: backgroundColor,
        borderColor: borderColor,
        borderWidth: borderWidth,
        elevated: elevated,
        child: child,
      );
    case 'specularborder':
    case 'metallicsheen':
    case 'sheen':
      return SpecularSurfaceCard(
        radius: radius,
        padding: padding,
        surfaceColor: backgroundColor,
        borderColor: borderColor,
        borderWidth: borderWidth,
        accentOverride: accentColor,
        surfaceStyle: shader.shaderMode ?? cardSurfaceStyle,
        elevated: elevated,
        child: child,
      );
    case 'auroraglass':
      return AuroraGlassSurface(
        radius: radius,
        padding: padding,
        animate: shader.animated,
        baseColor: backgroundColor,
        accentColor: accentColor,
        child: child,
      );
    case 'frostedacrylic':
      return _buildFrostedContainer(
        palette: palette,
        radius: radius,
        padding: padding,
        backgroundColor: backgroundColor,
        borderColor: borderColor,
        borderWidth: borderWidth,
        blurRadius: _numUniform(u, 'blurRadius') ?? blurSigma ?? 11.0,
        frostGrain: _numUniform(u, 'frostGrain') ?? 0.032,
        child: child,
      );
    case 'conicbeamborder':
      return ConicBeamBorder(
        radius: radius,
        padding: padding,
        accentOverride: accentColor,
        surfaceColor: backgroundColor,
        child: child,
      );
    case 'recessedwell':
      return RecessedWellSurface(
        radius: radius,
        padding: padding,
        baseColor: backgroundColor ?? palette.wellSurface,
        borderColor: borderColor,
        accentOverride: accentColor,
        depth: _numUniform(u, 'depth') ?? 1.0,
        child: child,
      );
    case 'claysoftemboss':
      return ClaySoftEmbossSurface(
        baseColor: backgroundColor,
        accentColor: accentColor,
        outlineColor: outline,
        borderRadius: radius,
        padding: padding,
        child: child,
      );
    case 'risomisregistercard':
      return RisoMisregisterCard(
        baseColor: backgroundColor,
        accentColor: accentColor,
        outlineColor: outline,
        borderRadius: radius,
        padding: padding,
        child: child,
      );
    case 'sumieinkbleed':
      return SumieInkBleedSurface(
        baseColor: backgroundColor,
        accentColor: accentColor,
        outlineColor: outline,
        borderRadius: radius,
        padding: padding,
        child: child,
      );
    case 'patinabrassbevel':
      return PatinaBrassBevelCard(
        baseColor: backgroundColor,
        accentColor: accentColor,
        outlineColor: outline,
        borderRadius: radius,
        padding: padding,
        child: child,
      );
    case 'pixelbevelquantize':
      return PixelBevelSurface(
        baseColor: backgroundColor,
        accentColor: accentColor,
        outlineColor: outline,
        borderRadius: radius,
        padding: padding,
        child: child,
      );
    case 'carvedstonerune':
      return CarvedStoneRuneSurface(
        baseColor: backgroundColor,
        accentColor: accentColor,
        outlineColor: outline,
        borderRadius: radius,
        padding: padding,
        child: child,
      );
    case 'wobblyinkcontour':
      return WobblyInkContourCard(
        baseColor: backgroundColor,
        accentColor: accentColor,
        outlineColor: outline,
        borderRadius: radius,
        padding: padding,
        child: child,
      );
    case 'flatgraphicsurface':
      return FlatGraphicSurface(
        baseColor: backgroundColor,
        outlineColor: outline,
        padding: padding,
        child: child,
      );
    case 'celshadedsurface':
      return CelShadedSurface(
        baseColor: backgroundColor,
        terminatorColor: accentColor,
        halftone: _numUniform(u, 'halftone') ?? 0.65,
        padding: padding,
        child: child,
      );
    case 'semiimpastosurface':
      return SemiImpastoSurface(
        baseColor: backgroundColor,
        outlineColor: outline,
        padding: padding,
        child: child,
      );
    case 'impastooilsurface':
      return ImpastoOilSurface(
        warmColor: backgroundColor,
        ridgeStrength: _numUniform(u, 'ridgeStrength') ?? 1.0,
        canvasStrength: _numUniform(u, 'canvasStrength') ?? 0.85,
        padding: padding,
        child: child,
      );
    case 'anisotropicmetal':
      return AnisotropicBrushedMetal(
        padding: padding,
        radius: radius,
        brushAngle: _numUniform(u, 'brushAngle') ?? 0.0,
        baseColor: backgroundColor,
        accentColor: accentColor,
        outlineColor: outline,
        child: child,
      );
    case 'voronoicrystal':
      return VoronoiCrystalSurface(
        padding: padding,
        radius: radius,
        scale: _numUniform(u, 'scale') ?? 4.6,
        baseColor: backgroundColor,
        accentColor: accentColor,
        child: child,
      );
    case 'thinfilmiridescence':
      return ThinFilmIridescenceCard(
        padding: padding,
        radius: radius,
        filmStrength: _numUniform(u, 'filmStrength') ?? 1.0,
        baseColor: backgroundColor,
        accentColor: accentColor,
        child: child,
      );
    case 'halftonedither':
      return HalftoneDitherSurface(
        padding: padding,
        radius: radius,
        mode: shader.shaderMode ?? 0,
        density: _numUniform(u, 'density') ?? 4.0,
        accentOverride: accentColor,
        baseColor: backgroundColor,
        borderColor: borderColor,
        child: child,
      );
    case 'blueprintgrid':
      return ProceduralBlueprintGrid(
        padding: padding,
        radius: radius,
        mode: shader.shaderMode ?? 1,
        accentOverride: accentColor,
        baseColor: backgroundColor,
        borderColor: borderColor,
        child: child,
      );
    case 'sdfsoftshadow':
      return SdfSoftShadowStage(
        padding: padding,
        radius: radius,
        lightRadius: _numUniform(u, 'lightRadius') ?? 210.0,
        baseColor: backgroundColor,
        borderColor: borderColor,
        child: child,
      );
    case 'clearcoatbevel':
      return ShaderBevelSurface(
        radius: radius,
        bevelWidth: _numUniform(u, 'bevelWidth') ?? 9.0,
        baseColor: backgroundColor ?? palette.surface,
        accentColor: accent,
        hovered: false,
        pressed: false,
        disabled: false,
        child: Padding(padding: padding, child: child),
      );
    case 'subsurfaceglow':
      return ShaderSubsurfaceSurface(
        radius: radius,
        tint: backgroundColor ?? accent,
        hovered: false,
        pressed: false,
        disabled: false,
        child: Padding(padding: padding, child: child),
      );
    default:
      return null;
  }
}

const Set<String> _kCanonicalArtStyleKeys = <String>{
  'swissfluent',
  'editorialpaper',
  'spatialglass',
  'tactileclay',
  'neobrutalistriso',
  'luxuryhorology',
  'cybertactical',
  'retropixel',
  'animecel',
  'watercolorstorybook',
  'washiinkwash',
  'darkfantasygothic',
  'steampunkartisan',
  'handdrawnsketch',
};

/// Returns true when [artStyleId] maps to a canonical flagship card surface.
bool hasArtStyleCardSurface(String artStyleId) =>
    _kCanonicalArtStyleKeys.contains(normalizeShaderKey(artStyleId));

/// Dispatches any of the 14 canonical art styles to its flagship card surface widget.
/// Note: `spatial_glass` cards stay zero-FBO optical glass; use `glassBanner: true` or
/// explicit `frosted_acrylic` / `blurSigma` for opt-in `BackdropFilter` blur.
Widget? buildArtStyleCardSurface({
  required String artStyleId,
  required StudioSkinPalette palette,
  required double radius,
  required EdgeInsetsGeometry padding,
  required Color? backgroundColor,
  required Color? borderColor,
  required Color? accentColor,
  required double borderWidth,
  required bool elevated,
  required bool shaderCardsEnabled,
  int? cardSurfaceStyle,
  required Widget child,
}) {
  switch (normalizeShaderKey(artStyleId)) {
    case 'swissfluent':
      return SpecularSurfaceCard(
        radius: radius,
        padding: padding,
        surfaceColor: backgroundColor,
        borderColor: borderColor,
        borderWidth: borderWidth,
        accentOverride: accentColor,
        surfaceStyle: cardSurfaceStyle ?? (palette.isDark ? 2 : 1),
        elevated: elevated,
        child: child,
      );
    case 'editorialpaper':
      return shaderCardsEnabled
          ? SdfSoftShadowStage(
              padding: padding,
              radius: radius,
              baseColor: backgroundColor,
              borderColor: borderColor,
              child: child,
            )
          : _buildFlatCard(
              palette,
              radius: radius,
              padding: padding,
              backgroundColor: backgroundColor,
              borderColor: borderColor,
              borderWidth: borderWidth,
              elevated: elevated,
              child: child,
            );
    case 'spatialglass':
      final glassBg = (backgroundColor ?? palette.surface)
          .withValues(alpha: palette.isDark ? 0.84 : 0.88);
      final glassBorder = borderColor ??
          Color.lerp(palette.border, accentColor ?? palette.accent, 0.28);
      return SpecularSurfaceCard(
        radius: radius,
        padding: padding,
        surfaceColor: glassBg,
        borderColor: glassBorder,
        borderWidth: borderWidth,
        accentOverride: accentColor,
        surfaceStyle: palette.isDark ? 2 : 0,
        elevated: elevated,
        child: child,
      );
    case 'tactileclay':
      return ClaySoftEmbossSurface(
        baseColor: backgroundColor,
        accentColor: accentColor,
        outlineColor: borderColor,
        borderRadius: radius,
        padding: padding,
        child: child,
      );
    case 'neobrutalistriso':
      return RisoMisregisterCard(
        baseColor: backgroundColor,
        accentColor: accentColor,
        outlineColor: borderColor,
        borderRadius: radius,
        padding: padding,
        child: child,
      );
    case 'luxuryhorology':
      return AnisotropicBrushedMetal(
        padding: padding,
        radius: radius,
        baseColor: backgroundColor,
        accentColor: accentColor,
        outlineColor: borderColor,
        child: child,
      );
    case 'cybertactical':
      final cyberBorder = borderColor ??
          Color.lerp(
            palette.border,
            accentColor ?? palette.accent,
            palette.isDark ? 0.26 : 0.18,
          );
      return SpecularSurfaceCard(
        radius: radius,
        padding: padding,
        surfaceColor: backgroundColor,
        borderColor: cyberBorder,
        borderWidth: borderWidth,
        accentOverride: accentColor,
        surfaceStyle: 3,
        elevated: elevated,
        child: child,
      );
    case 'retropixel':
      return PixelBevelSurface(
        baseColor: backgroundColor,
        accentColor: accentColor,
        outlineColor: borderColor,
        borderRadius: radius,
        padding: padding,
        child: child,
      );
    case 'animecel':
      return CelShadedSurface(
        baseColor: backgroundColor,
        terminatorColor: accentColor,
        shadowColor: borderColor,
        padding: padding,
        child: child,
      );
    case 'watercolorstorybook':
      return SemiImpastoSurface(
        baseColor: backgroundColor,
        bounceColor: accentColor,
        outlineColor: borderColor,
        padding: padding,
        child: child,
      );
    case 'washiinkwash':
      return SumieInkBleedSurface(
        baseColor: backgroundColor,
        accentColor: accentColor,
        outlineColor: borderColor,
        borderRadius: radius,
        padding: padding,
        child: child,
      );
    case 'darkfantasygothic':
      return CarvedStoneRuneSurface(
        baseColor: backgroundColor,
        accentColor: accentColor,
        outlineColor: borderColor,
        borderRadius: radius,
        padding: padding,
        child: child,
      );
    case 'steampunkartisan':
      return PatinaBrassBevelCard(
        baseColor: backgroundColor,
        accentColor: accentColor,
        outlineColor: borderColor,
        borderRadius: radius,
        padding: padding,
        child: child,
      );
    case 'handdrawnsketch':
      return WobblyInkContourCard(
        baseColor: backgroundColor,
        accentColor: accentColor,
        outlineColor: borderColor,
        borderRadius: radius,
        padding: padding,
        child: child,
      );
    default:
      return null;
  }
}

/// Full `StudioMaterialRenderer` implementation wiring `IShader`, multi-slot `ITexture`,
/// `artStyle` dispatch, `svgFinish`, physical properties, and optional page [defaultMaterial].
Widget buildShaderMaterialSurface({
  required BuildContext context,
  required StudioSkinPalette palette,
  required int cardSurfaceStyle,
  required SvgMaterialFinish skinSvgFinish,
  required StudioSurfaceMaterialConfig materials,
  required String? skinArtStyle,
  IMaterial? defaultMaterial,
  StudioSurfaceTextureSpec? textureOverride,
  required StudioMaterialRenderSpec spec,
  required Widget child,
  bool forceCornerOrnament = false,
  required Widget Function(BuildContext, StudioWellSpec, Widget) buildWellFallback,
}) {
  final material = spec.material;
  final props = material.properties;
  final shader = material.shader;
  final hasEnabledShader = shader != null && shader.enabled;
  final canInheritDefault = defaultMaterial != null &&
      !identical(material, defaultMaterial) &&
      !spec.ignoreDefaultMaterial &&
      !(props.ignoreDefaultMaterial ?? false) &&
      !hasEnabledShader &&
      props.surfaceRole != KernelMaterialSurfaceRole.transparent &&
      props.surfaceRole != KernelMaterialSurfaceRole.well &&
      props.artStyle == null &&
      !((props.roughness ?? 0) >= 0.8) &&
      !((props.metallic ?? 0) >= 0.5);
  final effectiveShader = hasEnabledShader
      ? shader
      : (canInheritDefault &&
              defaultMaterial.shader != null &&
              defaultMaterial.shader!.enabled
          ? defaultMaterial.shader
          : null);
  final hasEffectiveShader = effectiveShader != null && effectiveShader.enabled;
  final effectiveArtStyle = props.artStyle ??
      (canInheritDefault ? defaultMaterial.properties.artStyle : null) ??
      skinArtStyle;
  final effectiveSvgFinish = resolveSvgFinishToken(
    props.svgFinish ?? (canInheritDefault ? defaultMaterial.properties.svgFinish : null),
    skinSvgFinish,
  );
  final normalizedShaderKey =
      hasEffectiveShader ? normalizeShaderKey(effectiveShader.shaderId) : null;
  final isFlatShader = normalizedShaderKey == 'flat' || normalizedShaderKey == 'none';
  final isFrostedShader = normalizedShaderKey == 'frostedacrylic';

  final surfaceTex = textureOverride ??
      resolveSurfaceTexture(
        resolveStudioSurfaceTexture(material) ??
            (canInheritDefault ? resolveStudioSurfaceTexture(defaultMaterial) : null),
        props.surfaceRole == KernelMaterialSurfaceRole.well
            ? materials.textureWells
            : materials.textureCards,
        materials,
      );
  final backdropTex = material.getTexture(KernelMaterialTextureSlotKind.backdrop);
  final ornamentTex = material.getTexture(KernelMaterialTextureSlotKind.ornament);

  final effectiveBg = spec.backgroundColor;
  final accent = spec.accentColor ?? palette.accent;
  final baseColorForTex = effectiveBg ??
      (props.surfaceRole == KernelMaterialSurfaceRole.well
          ? palette.wellSurface
          : palette.surface);

  Widget wrapFlatWithOptionalTexture(Widget content, EdgeInsetsGeometry pad) {
    if (surfaceTex == null) {
      return _buildFlatCard(
        palette,
        radius: spec.radius,
        padding: pad,
        backgroundColor: effectiveBg,
        borderColor: spec.borderColor,
        borderWidth: spec.borderWidth,
        elevated: spec.elevated,
        child: content,
      );
    }
    return buildTexturedCardShell(
      palette: palette,
      spec: StudioCardSpec(
        radius: spec.radius,
        padding: pad,
        backgroundColor: effectiveBg,
        borderColor: spec.borderColor,
        borderWidth: spec.borderWidth,
        accentColor: accent,
        elevated: spec.elevated,
        texture: surfaceTex,
      ),
      texture: surfaceTex,
      buildForeground: (bg, _) => _buildFlatCard(
        palette,
        radius: spec.radius,
        padding: pad,
        backgroundColor: bg,
        borderColor: spec.borderColor,
        borderWidth: spec.borderWidth,
        elevated: false,
        child: content,
      ),
    );
  }

  Widget wrapSpecularWithOptionalTexture(int styleIdx) {
    if (surfaceTex == null) {
      return SpecularSurfaceCard(
        radius: spec.radius,
        padding: spec.padding,
        surfaceColor: effectiveBg,
        borderColor: spec.borderColor,
        borderWidth: spec.borderWidth,
        accentOverride: accent,
        surfaceStyle: styleIdx,
        elevated: spec.elevated,
        child: child,
      );
    }
    return buildTexturedCardShell(
      palette: palette,
      spec: StudioCardSpec(
        radius: spec.radius,
        padding: spec.padding,
        backgroundColor: effectiveBg,
        borderColor: spec.borderColor,
        borderWidth: spec.borderWidth,
        accentColor: accent,
        elevated: spec.elevated,
        texture: surfaceTex,
      ),
      texture: surfaceTex,
      buildForeground: (bg, elevated) => SpecularSurfaceCard(
        radius: spec.radius,
        padding: spec.padding,
        surfaceColor: bg,
        borderColor: spec.borderColor,
        borderWidth: spec.borderWidth,
        accentOverride: accent,
        surfaceStyle: styleIdx,
        elevated: elevated,
        child: child,
      ),
    );
  }

  Widget wrapOpaqueWithOptionalTexture(
    Widget Function(EdgeInsetsGeometry pad, Widget content) builder,
  ) {
    if (surfaceTex == null) {
      return builder(spec.padding, child);
    }
    return buildTexturedSurfaceLayer(
      texture: surfaceTex,
      radius: spec.radius,
      baseColor: baseColorForTex,
      overlayTextureOverShader: true,
      baseLayer: builder(EdgeInsets.zero, const SizedBox.shrink()),
      child: Padding(padding: spec.padding, child: child),
    );
  }

  Widget? surface;

  // 1. Explicit IShader (or inherited page defaultMaterial shader) takes highest priority.
  if (hasEffectiveShader) {
    if (isFlatShader) {
      surface = wrapFlatWithOptionalTexture(child, spec.padding);
    } else if (normalizedShaderKey == 'specularborder' ||
        normalizedShaderKey == 'metallicsheen' ||
        normalizedShaderKey == 'sheen') {
      surface = wrapSpecularWithOptionalTexture(effectiveShader.shaderMode ?? cardSurfaceStyle);
    } else if (surfaceTex == null) {
      surface = buildExplicitShaderSurface(
        shader: effectiveShader,
        palette: palette,
        radius: spec.radius,
        padding: spec.padding,
        backgroundColor: effectiveBg,
        borderColor: spec.borderColor,
        accentColor: spec.accentColor,
        borderWidth: spec.borderWidth,
        elevated: spec.elevated,
        cardSurfaceStyle: cardSurfaceStyle,
        blurSigma: props.blurSigma,
        child: child,
      );
    } else {
      final probe = buildExplicitShaderSurface(
        shader: effectiveShader,
        palette: palette,
        radius: spec.radius,
        padding: EdgeInsets.zero,
        backgroundColor: effectiveBg,
        borderColor: spec.borderColor,
        accentColor: spec.accentColor,
        borderWidth: spec.borderWidth,
        elevated: spec.elevated,
        cardSurfaceStyle: cardSurfaceStyle,
        blurSigma: props.blurSigma,
        child: const SizedBox.shrink(),
      );
      if (probe != null) {
        surface = buildTexturedSurfaceLayer(
          texture: surfaceTex,
          radius: spec.radius,
          baseColor: baseColorForTex,
          overlayTextureOverShader: true,
          baseLayer: probe,
          child: Padding(padding: spec.padding, child: child),
        );
      }
    }
  }

  // 2. Well surface role (when no explicit shader overrode it).
  if (surface == null && props.surfaceRole == KernelMaterialSurfaceRole.well) {
    surface = buildWellFallback(
      context,
      StudioWellSpec(
        radius: spec.radius,
        padding: spec.padding,
        backgroundColor: effectiveBg,
        borderColor: spec.suppressInnerBorder ? const Color(0x00000000) : spec.borderColor,
        accentColor: spec.accentColor,
        texture: surfaceTex,
      ),
      child,
    );
  }

  // 3. Explicit non-card token roles (canvas / surface / accent / danger / transparent).
  final isTokenRole = props.surfaceRole == KernelMaterialSurfaceRole.canvas ||
      props.surfaceRole == KernelMaterialSurfaceRole.surface ||
      props.surfaceRole == KernelMaterialSurfaceRole.accent ||
      props.surfaceRole == KernelMaterialSurfaceRole.danger ||
      props.surfaceRole == KernelMaterialSurfaceRole.transparent;
  if (surface == null && isTokenRole && props.artStyle == null) {
    final fallbackBg = switch (props.surfaceRole) {
      KernelMaterialSurfaceRole.canvas => palette.canvas,
      KernelMaterialSurfaceRole.surface => palette.surface,
      KernelMaterialSurfaceRole.accent => palette.accent,
      KernelMaterialSurfaceRole.danger => palette.danger,
      _ => null,
    };
    final bg = effectiveBg ?? fallbackBg;
    final elev = props.elevation ?? 0;
    final border = !spec.suppressInnerBorder && (props.borderWidth ?? 0) > 0
        ? Border.all(
            color: spec.borderColor ?? palette.border,
            width: props.borderWidth!,
          )
        : null;
    final shadows = elev > 0
        ? <BoxShadow>[
            BoxShadow(
              color: const Color(0x1A000000),
              blurRadius: elev * 3,
              offset: Offset(0, elev),
            ),
          ]
        : null;
    surface = (bg == null && border == null && shadows == null)
        ? child
        : DecoratedBox(
            decoration: BoxDecoration(color: bg, border: border, boxShadow: shadows),
            child: child,
          );
  }

  // 4. Physical roughness/metallic shortcuts -> 14-style dispatch -> specular/flat fallback.
  if (surface == null) {
    final roughness = props.roughness;
    final metallic = props.metallic;
    if (roughness != null && roughness >= 0.8 && !hasEnabledShader && effectiveArtStyle == null) {
      surface = wrapFlatWithOptionalTexture(child, spec.padding);
    } else if (metallic != null &&
        metallic >= 0.5 &&
        !hasEnabledShader &&
        effectiveArtStyle == null) {
      surface = wrapOpaqueWithOptionalTexture(
        (pad, content) => AnisotropicBrushedMetal(
          padding: pad,
          radius: spec.radius,
          baseColor: effectiveBg,
          accentColor: accent,
          outlineColor: spec.borderColor,
          child: content,
        ),
      );
    } else if (effectiveArtStyle != null &&
        materials.shaderCards &&
        hasArtStyleCardSurface(effectiveArtStyle)) {
      if (surfaceTex == null) {
        surface = buildArtStyleCardSurface(
          artStyleId: effectiveArtStyle,
          palette: palette,
          radius: spec.radius,
          padding: spec.padding,
          backgroundColor: effectiveBg,
          borderColor: spec.borderColor,
          accentColor: spec.accentColor,
          borderWidth: spec.borderWidth,
          elevated: spec.elevated,
          shaderCardsEnabled: materials.shaderCards,
          cardSurfaceStyle: cardSurfaceStyle,
          child: child,
        );
      } else {
        final baseLayer = buildArtStyleCardSurface(
          artStyleId: effectiveArtStyle,
          palette: palette,
          radius: spec.radius,
          padding: EdgeInsets.zero,
          backgroundColor: effectiveBg,
          borderColor: spec.borderColor,
          accentColor: spec.accentColor,
          borderWidth: spec.borderWidth,
          elevated: spec.elevated,
          shaderCardsEnabled: materials.shaderCards,
          cardSurfaceStyle: cardSurfaceStyle,
          child: const SizedBox.shrink(),
        )!;
        surface = buildTexturedSurfaceLayer(
          texture: surfaceTex,
          radius: spec.radius,
          baseColor: baseColorForTex,
          overlayTextureOverShader: true,
          baseLayer: baseLayer,
          child: Padding(padding: spec.padding, child: child),
        );
      }
    }
  }

  surface ??= materials.shaderCards
      ? wrapSpecularWithOptionalTexture(cardSurfaceStyle)
      : wrapFlatWithOptionalTexture(child, spec.padding);

  // 5. Multi-slot backdrop texture underlay.
  if (backdropTex != null && backdropTex.enabled) {
    final pattern = _resolvePatternById(backdropTex.textureId);
    final effStrength = (backdropTex.strength * backdropTex.opacity.clamp(0.0, 1.0)).clamp(0.0, 1.0);
    surface = ClipRRect(
      borderRadius: BorderRadius.circular(spec.radius),
      child: TactileTextureBackdrop(
        spec: pattern,
        baseColor: baseColorForTex,
        mode: backdropTex.useRelief ? TactileRenderMode.glslRelief : TactileRenderMode.softLight,
        ambientMode: AmbientWashMode.pure,
        strength: effStrength,
        tileScale: backdropTex.tileScale,
        child: surface,
      ),
    );
  }

  // 6. Physical post-effects: blurSigma (skip double blur on frosted_acrylic) & glowIntensity.
  final blurSigma = props.blurSigma ?? 0;
  if (blurSigma > 0 && !isFrostedShader) {
    surface = ClipRRect(
      borderRadius: BorderRadius.circular(spec.radius),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
        child: surface,
      ),
    );
  }

  final glowIntensity = props.glowIntensity ?? 0;
  if (glowIntensity > 0) {
    final glowAlpha = (glowIntensity * 0.45).clamp(0.0, 0.65);
    surface = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(spec.radius),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: accent.withValues(alpha: glowAlpha),
            blurRadius: 8.0 + glowIntensity * 18.0,
            spreadRadius: glowIntensity * 1.5,
          ),
        ],
      ),
      child: surface,
    );
  }

  // 7. Multi-slot ornament SVG frame (or StudioCardSpec.cornerOrnament).
  if (ornamentTex != null && ornamentTex.enabled) {
    surface = CornerOrnamentFrame(
      cornerSpec: resolveCornerOrnamentById(ornamentTex.textureId),
      primaryColor: palette.ink,
      accentColor: accent,
      cornerSize: 18,
      inset: 4,
      opacity: ornamentTex.opacity.clamp(0.0, 1.0),
      finish: effectiveSvgFinish,
      isDarkOverride: palette.isDark,
      child: surface,
    );
  } else if (forceCornerOrnament) {
    surface = CornerOrnamentFrame(
      cornerSpec: kCornerOrnaments[1],
      primaryColor: palette.ink,
      accentColor: accent,
      cornerSize: 18,
      inset: 4,
      finish: effectiveSvgFinish,
      isDarkOverride: palette.isDark,
      child: surface,
    );
  }

  return surface;
}
