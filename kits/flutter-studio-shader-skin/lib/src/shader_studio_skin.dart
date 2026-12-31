import 'dart:ui' as ui;
import 'package:flutter/widgets.dart';
import 'package:flutter_fluent_studio_kit/flutter_fluent_studio_kit.dart';
import 'package:flutter_shader_kit/flutter_shader_kit.dart';
import 'package:flutter_svg_kit/flutter_svg_kit.dart';
import 'package:flutter_texture_kit/flutter_texture_kit.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'nine_slice_frame_surface.dart';
import 'shader_control_surfaces.dart';
import 'shader_material_dispatch.dart';
import 'shader_surface_texture.dart';

/// Concrete [StudioSkin] & [StudioMaterialRenderer] adapter binding
/// `flutter_fluent_studio_kit`'s abstract slots to GLSL 460 shaders (`flutter_shader_kit`),
/// tactile textures (`flutter_texture_kit`), and SVG ornaments (`flutter_svg_kit`).
class ShaderStudioSkin implements StudioSkin, StudioMaterialRenderer {
  const ShaderStudioSkin({
    required this.palette,
    this.cardSurfaceStyle = 1,
    this.svgFinish = SvgMaterialFinish.flat,
    this.useBackdropBlur = true,
    this.materials = const StudioSurfaceMaterialConfig(),
    this.artStyle,
    this.defaultMaterial,
    this.translucentSurfaces = false,
    this.accentSecondary,
    this.frameBorder,
    this.frameRecolorProgram,
    this.moodTintedSurfaces = false,
  });

  @override
  final StudioSkinPalette palette;

  final int cardSurfaceStyle;
  final SvgMaterialFinish svgFinish;
  final bool useBackdropBlur;
  final StudioSurfaceMaterialConfig materials;
  final String? artStyle;
  final IMaterial? defaultMaterial;
  final bool translucentSurfaces;
  final Color? accentSecondary;
  final StudioNineSliceFrameConfig? frameBorder;
  final ui.FragmentProgram? frameRecolorProgram;
  final bool moodTintedSurfaces;

  bool get _useMoodGlass => moodTintedSurfaces || frameBorder != null;
  Color get _effectiveAccentSecondary => accentSecondary ?? palette.accent;

  Color _moodSurfaceTint(Color base, {required bool isWell}) {
    final dark = palette.isDark;
    final weight = isWell ? (dark ? 0.11 : 0.06) : (dark ? 0.08 : 0.04);
    return Color.lerp(base, palette.accent, weight)!;
  }

  Widget _buildFrameOverlay(StudioNineSliceFrameConfig cfg) {
    return Positioned(
      left: -cfg.outset,
      right: -cfg.outset,
      top: -cfg.outset,
      bottom: -cfg.outset,
      child: IgnorePointer(
        child: ExcludeSemantics(
          child: NineSliceRecolorOverlay(
            config: cfg,
            program: frameRecolorProgram,
            borderColor: palette.border,
            accentColor: palette.accent,
            accentSecondary: _effectiveAccentSecondary,
            inkColor: palette.ink,
            isDark: palette.isDark,
          ),
        ),
      ),
    );
  }

  @override
  StudioSurfaceShape get defaultShape => StudioSurfaceShape.rounded;

  @override
  bool get primaryPrefersLightInk => true;

  @override
  bool get controlUsesPaletteInk => true;

  @override
  Widget buildMaterialSurface(
    BuildContext context,
    StudioMaterialRenderSpec spec,
    Widget child,
  ) {
    return buildShaderMaterialSurface(
      context: context,
      palette: palette,
      cardSurfaceStyle: cardSurfaceStyle,
      skinSvgFinish: svgFinish,
      materials: materials,
      skinArtStyle: artStyle,
      defaultMaterial: defaultMaterial,
      spec: spec,
      child: child,
      buildWellFallback: (ctx, wellSpec, content) =>
          _buildWellSurfaceCore(ctx, wellSpec, content),
    );
  }

  @override
  Widget buildCardSurface(BuildContext context, StudioCardSpec spec, Widget child) {
    final int depth = _useMoodGlass ? StudioSurfaceNestingScope.depthOf(context) : 0;
    final Widget content = _useMoodGlass
        ? StudioSurfaceNestingScope(depth: depth + 1, child: child)
        : child;

    // Dedicated lightweight path for compact badges/chips: never trigger BackdropFilter,
    // heavy craft card shaders, RepaintBoundary, or globalPointer subscriptions.
    if (spec.isBadge && spec.material == null && !spec.beamHighlight && !spec.glassBanner) {
      final rawBg = spec.backgroundColor ?? palette.surface;
      final bg = (translucentSurfaces && rawBg.a >= 0.99)
          ? rawBg.withValues(alpha: palette.isDark ? 0.66 : 0.72)
          : rawBg;
      final borderCol = spec.selected
          ? (spec.accentColor ?? palette.accent)
          : (spec.borderColor ?? palette.border);
      final borderW = spec.selected ? 1.5 : spec.borderWidth;
      final badge = Container(
        padding: spec.padding,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(spec.radius),
          border: borderW > 0 ? Border.all(color: borderCol, width: borderW) : null,
        ),
        child: content,
      );
      if (spec.texture != null) {
        return buildTexturedSurfaceLayer(
          texture: spec.texture!,
          radius: spec.radius,
          baseColor: bg,
          baseLayer: badge,
          child: content,
        );
      }
      return badge;
    }

    if (spec.material != null) {
      final accent = spec.selected ? (spec.accentColor ?? palette.accent) : spec.accentColor;
      final borderWidth = spec.selected ? 1.8 : spec.borderWidth;
      return buildShaderMaterialSurface(
        context: context,
        palette: palette,
        cardSurfaceStyle: cardSurfaceStyle,
        skinSvgFinish: svgFinish,
        materials: materials,
        skinArtStyle: artStyle,
        defaultMaterial: defaultMaterial,
        textureOverride: spec.texture,
        spec: StudioMaterialRenderSpec(
          material: spec.material!,
          radius: spec.radius,
          padding: spec.padding,
          backgroundColor: spec.backgroundColor,
          borderColor: spec.selected ? (spec.accentColor ?? palette.accent) : spec.borderColor,
          accentColor: accent,
          borderWidth: borderWidth,
          elevated: spec.elevated,
          ignoreDefaultMaterial: spec.ignoreDefaultMaterial,
        ),
        forceCornerOrnament: spec.cornerOrnament,
        child: content,
        buildWellFallback: (ctx, wellSpec, inner) =>
            _buildWellSurfaceCore(ctx, wellSpec, inner),
      );
    }
    if (spec.glassBanner) {
      return AuroraGlassSurface(
        radius: spec.radius,
        padding: spec.padding,
        child: content,
      );
    }
    final tex = resolveSurfaceTexture(spec.texture, materials.textureCards, materials);
    final accent = spec.selected ? (spec.accentColor ?? palette.accent) : spec.accentColor;

    Widget wrapOrnament(Widget surface) {
      if (!spec.cornerOrnament) return surface;
      return CornerOrnamentFrame(
        cornerSpec: kCornerOrnaments[1],
        primaryColor: palette.ink,
        accentColor: accent ?? palette.accent,
        cornerSize: 18,
        inset: 4,
        finish: svgFinish,
        isDarkOverride: palette.isDark,
        child: surface,
      );
    }

    if (_useMoodGlass && !spec.ignoreDefaultMaterial && !spec.beamHighlight) {
      final cfg = frameBorder;
      final bool isNested = cfg != null && cfg.topLevelOnly && depth > 0;
      if (isNested) {
        final effectiveWidth = spec.selected
            ? 1.8
            : (spec.borderWidth > 0 ? spec.borderWidth : 1.0);
        return wrapOrnament(
          _buildMoodFrostedCard(
            spec,
            content,
            nested: true,
            effectiveBorderWidth: effectiveWidth,
          ),
        );
      }
      final effectiveWidth = spec.selected
          ? 1.8
          : (cfg != null && frameRecolorProgram != null ? 0.0 : spec.borderWidth);
      final surface = wrapOrnament(
        _buildMoodFrostedCard(
          spec,
          content,
          nested: false,
          effectiveBorderWidth: effectiveWidth,
          texture: tex,
        ),
      );
      if (cfg == null) return surface;
      return Stack(
        fit: StackFit.passthrough,
        clipBehavior: Clip.none,
        children: [
          surface,
          _buildFrameOverlay(cfg),
        ],
      );
    }

    if (translucentSurfaces && !spec.ignoreDefaultMaterial && !spec.beamHighlight) {
      return wrapOrnament(_buildTranslucentGlassCard(spec, content));
    }

    // Inherit page defaultMaterial for plain StudioCard when not opted out.
    if (!spec.beamHighlight && !spec.ignoreDefaultMaterial && defaultMaterial != null) {
      final borderWidth = spec.selected ? 1.8 : spec.borderWidth;
      return buildShaderMaterialSurface(
        context: context,
        palette: palette,
        cardSurfaceStyle: cardSurfaceStyle,
        skinSvgFinish: svgFinish,
        materials: materials,
        skinArtStyle: artStyle,
        defaultMaterial: defaultMaterial,
        textureOverride: spec.texture,
        spec: StudioMaterialRenderSpec(
          material: defaultMaterial!,
          radius: spec.radius,
          padding: spec.padding,
          backgroundColor: spec.backgroundColor,
          borderColor: spec.selected ? (spec.accentColor ?? palette.accent) : spec.borderColor,
          accentColor: accent,
          borderWidth: borderWidth,
          elevated: spec.elevated,
        ),
        forceCornerOrnament: spec.cornerOrnament,
        child: child,
        buildWellFallback: (ctx, wellSpec, content) =>
            _buildWellSurfaceCore(ctx, wellSpec, content),
      );
    }

    if (materials.shaderCards &&
        !spec.beamHighlight &&
        artStyle != null &&
        hasArtStyleCardSurface(artStyle!)) {
      final effectiveBorderColor =
          spec.selected ? (spec.accentColor ?? palette.accent) : spec.borderColor;
      final effectiveBorderWidth = spec.selected ? 1.8 : spec.borderWidth;
      if (tex == null) {
        return wrapOrnament(
          buildArtStyleCardSurface(
            artStyleId: artStyle!,
            palette: palette,
            radius: spec.radius,
            padding: spec.padding,
            backgroundColor: spec.backgroundColor,
            borderColor: effectiveBorderColor,
            accentColor: accent,
            borderWidth: effectiveBorderWidth,
            elevated: spec.elevated,
            shaderCardsEnabled: materials.shaderCards,
            cardSurfaceStyle: cardSurfaceStyle,
            child: child,
          )!,
        );
      }
      final baseLayer = buildArtStyleCardSurface(
        artStyleId: artStyle!,
        palette: palette,
        radius: spec.radius,
        padding: EdgeInsets.zero,
        backgroundColor: spec.backgroundColor,
        borderColor: effectiveBorderColor,
        accentColor: accent,
        borderWidth: effectiveBorderWidth,
        elevated: spec.elevated,
        shaderCardsEnabled: materials.shaderCards,
        cardSurfaceStyle: cardSurfaceStyle,
        child: const SizedBox.shrink(),
      )!;
      return wrapOrnament(
        buildTexturedSurfaceLayer(
          texture: tex,
          radius: spec.radius,
          baseColor: spec.backgroundColor ?? palette.surface,
          overlayTextureOverShader: true,
          baseLayer: baseLayer,
          child: Padding(padding: spec.padding, child: child),
        ),
      );
    }

    if (!materials.shaderCards && !spec.beamHighlight) {
      if (tex == null) {
        return FlatStudioSkin(palette: palette).buildCardSurface(context, spec, child);
      }
      return buildTexturedCardShell(
        palette: palette,
        spec: spec,
        texture: tex,
        buildForeground: (bg, _) {
          final effectiveBorderWidth = spec.selected ? 1.6 : spec.borderWidth;
          return Container(
            padding: spec.padding,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(spec.radius),
              border: effectiveBorderWidth > 0
                  ? Border.all(
                      color: spec.selected ? (spec.accentColor ?? palette.accent) : (spec.borderColor ?? palette.border),
                      width: effectiveBorderWidth,
                    )
                  : null,
            ),
            child: child,
          );
        },
      );
    }

    if (spec.beamHighlight) {
      return wrapOrnament(
        ConicBeamBorder(
          radius: spec.radius,
          padding: spec.padding,
          accentOverride: accent,
          surfaceColor: spec.backgroundColor,
          child: child,
        ),
      );
    }

    Widget buildSpecular(Color? bg, bool elevated) => SpecularSurfaceCard(
          radius: spec.radius,
          padding: spec.padding,
          surfaceColor: bg,
          borderColor: spec.selected ? (spec.accentColor ?? palette.accent) : spec.borderColor,
          borderWidth: spec.selected ? 1.8 : spec.borderWidth,
          accentOverride: accent,
          surfaceStyle: cardSurfaceStyle,
          elevated: elevated,
          child: child,
        );

    final surface = tex != null
        ? buildTexturedCardShell(
            palette: palette,
            spec: spec,
            texture: tex,
            buildForeground: (bg, elevated) => buildSpecular(bg, elevated),
          )
        : buildSpecular(spec.backgroundColor, spec.elevated);

    return wrapOrnament(surface);
  }

  Widget _buildTranslucentGlassCard(StudioCardSpec spec, Widget child) {
    final base = spec.backgroundColor ?? palette.surface;
    final effectiveRadius = BorderRadius.circular(spec.radius);
    final borderColor = spec.selected
        ? (spec.accentColor ?? palette.accent)
        : (spec.borderColor ?? (palette.isDark ? const Color(0x3DFFFFFF) : palette.border));
    final borderWidth = spec.selected ? 1.8 : spec.borderWidth;
    final panel = Container(
      padding: spec.padding,
      decoration: BoxDecoration(
        color: base.withValues(alpha: palette.isDark ? 0.54 : 0.62),
        borderRadius: effectiveRadius,
        border: borderWidth > 0 ? Border.all(color: borderColor, width: borderWidth) : null,
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: effectiveRadius,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            const Color(0xFFFFFFFF).withValues(alpha: palette.isDark ? 0.09 : 0.24),
            const Color(0xFFFFFFFF).withValues(alpha: 0.0),
          ],
          stops: const <double>[0.0, 0.36],
        ),
      ),
      child: child,
    );
    final Widget frosted = useBackdropBlur
        ? ClipRRect(
            borderRadius: effectiveRadius,
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
              child: panel,
            ),
          )
        : panel;
    if (!spec.elevated) return frosted;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: effectiveRadius,
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Color(palette.isDark ? 0x42000000 : 0x16000000),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: frosted,
    );
  }

  Widget _buildMoodFrostedCard(
    StudioCardSpec spec,
    Widget child, {
    required bool nested,
    required double effectiveBorderWidth,
    StudioSurfaceTextureSpec? texture,
  }) {
    final dark = palette.isDark;
    final rawBase = spec.backgroundColor ?? palette.surface;
    final isDefaultSurface = rawBase == palette.surface;
    final sec = _effectiveAccentSecondary;
    final alpha = nested ? (dark ? 0.60 : 0.74) : (dark ? 0.54 : 0.62);
    final topColor = (isDefaultSurface
            ? Color.lerp(rawBase, palette.accent, dark ? 0.085 : 0.04)!
            : _moodSurfaceTint(rawBase, isWell: false))
        .withValues(alpha: alpha);
    final bottomColor = (isDefaultSurface
            ? Color.lerp(rawBase, sec, dark ? 0.06 : 0.03)!
            : Color.lerp(rawBase, sec, dark ? 0.04 : 0.02)!)
        .withValues(alpha: alpha);
    final radius = BorderRadius.circular(spec.radius);
    final borderColor = spec.selected
        ? (spec.accentColor ?? palette.accent)
        : (spec.borderColor ??
            Color.lerp(palette.border, palette.accent, dark ? 0.36 : 0.26)!);
    final BoxDecoration panelDecoration = BoxDecoration(
      borderRadius: radius,
      border: effectiveBorderWidth > 0
          ? Border.all(color: borderColor, width: effectiveBorderWidth)
          : null,
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: <Color>[topColor, bottomColor],
      ),
    );
    final BoxDecoration? panelForeground = nested
        ? null
        : BoxDecoration(
            borderRadius: radius,
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: <Color>[
                const Color(0xFFFFFFFF).withValues(alpha: dark ? 0.08 : 0.22),
                const Color(0xFFFFFFFF).withValues(alpha: 0.0),
              ],
              stops: const <double>[0.0, 0.34],
            ),
          );
    if (nested) {
      return Container(
        padding: spec.padding,
        decoration: panelDecoration,
        foregroundDecoration: panelForeground,
        child: child,
      );
    }
    final Widget panel = texture != null
        ? buildTexturedSurfaceLayer(
            texture: texture,
            radius: spec.radius,
            baseColor: rawBase,
            overlayTextureOverShader: true,
            baseLayer: Container(
              padding: EdgeInsets.zero,
              decoration: panelDecoration,
              foregroundDecoration: panelForeground,
              child: const SizedBox.shrink(),
            ),
            child: Padding(padding: spec.padding, child: child),
          )
        : Container(
            padding: spec.padding,
            decoration: panelDecoration,
            foregroundDecoration: panelForeground,
            child: child,
          );
    final Widget frosted = useBackdropBlur
        ? ClipRRect(
            borderRadius: radius,
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
              child: panel,
            ),
          )
        : panel;
    if (!spec.elevated) return frosted;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Color(dark ? 0x42000000 : 0x16000000),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: frosted,
    );
  }

  Widget _buildMoodWellSurface(
    StudioWellSpec spec,
    Widget content,
    int depth,
  ) {
    final dark = palette.isDark;
    final radius = BorderRadius.circular(spec.radius);
    if (spec.isInput) {
      final neutralInput = dark
          ? Color.lerp(palette.wellSurface, palette.surface, 0.24)!
          : Color.lerp(palette.surface, palette.wellSurface, 0.40)!;
      final inputBase = _moodSurfaceTint(neutralInput, isWell: true);
      final inputTop = Color.lerp(
        inputBase,
        dark ? const Color(0xFF000000) : palette.ink,
        dark ? 0.08 : 0.03,
      )!
          .withValues(alpha: dark ? 0.64 : 0.74);
      final inputBottom = inputBase.withValues(alpha: dark ? 0.64 : 0.74);
      final inputBorder = Color.lerp(
        spec.borderColor ?? palette.border,
        palette.accent,
        dark ? 0.38 : 0.28,
      )!
          .withValues(alpha: dark ? 0.74 : 0.68);
      return Container(
        padding: spec.padding,
        decoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(color: inputBorder),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[inputTop, inputBottom],
          ),
        ),
        child: content,
      );
    }

    final rawBase = spec.backgroundColor ?? palette.wellSurface;
    final isCustomBg = spec.backgroundColor != null &&
        spec.backgroundColor != palette.wellSurface &&
        spec.backgroundColor != palette.surface;
    final borderColor = isCustomBg
        ? (spec.borderColor ?? palette.border)
        : Color.lerp(
            spec.borderColor ?? palette.border,
            palette.accent,
            dark ? 0.30 : 0.22,
          )!
            .withValues(alpha: dark ? 0.62 : 0.58);
    final sec = _effectiveAccentSecondary;
    final boxDecoration = isCustomBg
        ? BoxDecoration(
            color: rawBase.withValues(alpha: dark ? 0.60 : 0.68),
            borderRadius: radius,
            border: Border.all(color: borderColor),
          )
        : BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: borderColor),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[
                Color.lerp(rawBase, palette.accent, dark ? 0.11 : 0.055)!
                    .withValues(alpha: dark ? 0.50 : 0.58),
                Color.lerp(rawBase, sec, dark ? 0.085 : 0.04)!
                    .withValues(alpha: dark ? 0.50 : 0.58),
              ],
            ),
          );
    final wellBox = Container(
      padding: spec.padding,
      decoration: boxDecoration,
      child: content,
    );
    final cfg = frameBorder;
    if (cfg == null || !cfg.topLevelOnly || depth != 0 || frameRecolorProgram == null) {
      return wellBox;
    }
    final Widget frostedWell = useBackdropBlur
        ? ClipRRect(
            borderRadius: radius,
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
              child: wellBox,
            ),
          )
        : wellBox;
    return Stack(
      fit: StackFit.passthrough,
      clipBehavior: Clip.none,
      children: [
        frostedWell,
        Positioned(
          left: -cfg.outset,
          right: -cfg.outset,
          top: -cfg.outset,
          bottom: -cfg.outset,
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: LayoutBuilder(
                builder: (_, box) {
                  if (box.maxWidth < cfg.minWellWidth || box.maxHeight < cfg.minWellHeight) {
                    return const SizedBox.shrink();
                  }
                  return NineSliceRecolorOverlay(
                    config: cfg,
                    program: frameRecolorProgram,
                    borderColor: palette.border,
                    accentColor: palette.accent,
                    accentSecondary: sec,
                    inkColor: palette.ink,
                    isDark: dark,
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget buildWellSurface(BuildContext context, StudioWellSpec spec, Widget child) {
    final int depth = _useMoodGlass ? StudioSurfaceNestingScope.depthOf(context) : 0;
    final Widget content = _useMoodGlass
        ? StudioSurfaceNestingScope(depth: depth + 1, child: child)
        : child;
    if (spec.material != null) {
      return buildShaderMaterialSurface(
        context: context,
        palette: palette,
        cardSurfaceStyle: cardSurfaceStyle,
        skinSvgFinish: svgFinish,
        materials: materials,
        skinArtStyle: artStyle,
        defaultMaterial: defaultMaterial,
        spec: StudioMaterialRenderSpec(
          material: spec.material!,
          radius: spec.radius,
          padding: spec.padding,
          backgroundColor: spec.backgroundColor,
          borderColor: spec.borderColor,
          accentColor: spec.accentColor,
        ),
        child: content,
        buildWellFallback: (ctx, wellSpec, inner) =>
            _buildWellSurfaceCore(ctx, wellSpec, inner),
      );
    }
    if (_useMoodGlass) {
      return _buildMoodWellSurface(spec, content, depth);
    }
    return _buildWellSurfaceCore(context, spec, content);
  }

  Widget _buildWellSurfaceCore(BuildContext context, StudioWellSpec spec, Widget child) {
    final bool useShader = spec.isInput ? materials.shaderInputs : materials.shaderWells;
    final tex = resolveSurfaceTexture(
      spec.texture,
      spec.isInput ? materials.textureInputs : materials.textureWells,
      materials,
    );
    final rawBase = spec.backgroundColor ?? palette.wellSurface;
    final base = rawBase.a < 0.99 ? Color.alphaBlend(rawBase, palette.surface) : rawBase;
    if (translucentSurfaces && !spec.isInput && tex == null) {
      return Container(
        padding: spec.padding,
        decoration: BoxDecoration(
          color: rawBase.withValues(alpha: palette.isDark ? 0.58 : 0.66),
          borderRadius: BorderRadius.circular(spec.radius),
          border: Border.all(
            color: spec.borderColor ?? (palette.isDark ? const Color(0x2EFFFFFF) : palette.border),
          ),
        ),
        child: child,
      );
    }
    if (!useShader) {
      if (tex == null) {
        return FlatStudioSkin(palette: palette).buildWellSurface(context, spec, child);
      }
      final borderOnly = Container(
        padding: spec.padding,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(spec.radius),
          border: Border.all(color: spec.borderColor ?? palette.border),
        ),
        child: child,
      );
      return buildTexturedSurfaceLayer(
        texture: tex,
        radius: spec.radius,
        baseColor: base,
        baseLayer: borderOnly,
        child: child,
      );
    }
    if (tex != null) {
      return buildTexturedSurfaceLayer(
        texture: tex,
        radius: spec.radius,
        baseColor: base,
        overlayTextureOverShader: true,
        baseLayer: RecessedWellSurface(
          radius: spec.radius,
          padding: EdgeInsets.zero,
          baseColor: base,
          borderColor: spec.borderColor,
          accentOverride: spec.accentColor,
          depth: spec.depth,
          child: const SizedBox.expand(),
        ),
        child: Padding(padding: spec.padding, child: child),
      );
    }
    return RecessedWellSurface(
      radius: spec.radius,
      padding: spec.padding,
      baseColor: base,
      borderColor: spec.borderColor,
      accentOverride: spec.accentColor,
      depth: spec.depth,
      child: child,
    );
  }

  @override
  Widget buildControlSurface(BuildContext context, StudioControlSpec spec, Widget child) {
    final tex = resolveSurfaceTexture(spec.texture, materials.textureControls, materials);
    final bool activeFill = spec.selected || !spec.hoverOnlySurface || spec.hovered || spec.pressed;
    final accent = spec.accentColor ?? palette.accent;
    final Color resolvedBase = spec.outlined
        ? Color.lerp(palette.surface, accent, palette.isDark ? 0.16 : 0.08)!
        : (spec.selected
            ? Color.lerp(palette.surface, accent, palette.isDark ? 0.24 : 0.14)!
            : (spec.baseColor ?? palette.surface));
    if (!materials.shaderControls) {
      if (tex == null || !activeFill) {
        return FlatStudioSkin(palette: palette).buildControlSurface(context, spec, child);
      }
      return buildTexturedSurfaceLayer(
        texture: tex,
        radius: spec.radius,
        baseColor: resolvedBase,
        overlayTextureOverShader: true,
        baseLayer: FlatStudioSkin(palette: palette)
            .buildControlSurface(context, spec, const SizedBox.expand()),
        child: child,
      );
    }
    final ctrl = ShaderScope.maybeOf(context);
    final bool shaderReady =
        (ctrl?.enabled ?? false) && ctrl?.program(ShaderId.clearcoatBevel) != null;
    final bool showBevel = shaderReady && activeFill;

    if (showBevel) {
      if (tex != null) {
        return buildTexturedSurfaceLayer(
          texture: tex,
          radius: spec.radius,
          baseColor: resolvedBase,
          overlayTextureOverShader: true,
          baseLayer: ShaderBevelSurface(
            radius: spec.radius,
            bevelWidth: spec.bevelWidth,
            baseColor: resolvedBase,
            accentColor: accent,
            hovered: spec.hovered,
            pressed: spec.pressed,
            disabled: spec.disabled,
            outlined: spec.outlined,
            child: const SizedBox.expand(),
          ),
          child: child,
        );
      }
      return ShaderBevelSurface(
        radius: spec.radius,
        bevelWidth: spec.bevelWidth,
        baseColor: resolvedBase,
        accentColor: accent,
        hovered: spec.hovered,
        pressed: spec.pressed,
        disabled: spec.disabled,
        outlined: spec.outlined,
        child: child,
      );
    }

    return FlatStudioSkin(palette: palette).buildControlSurface(context, spec, child);
  }

  @override
  Widget buildPrimarySurface(BuildContext context, StudioPrimarySpec spec, Widget child) {
    final tex = resolveSurfaceTexture(spec.texture, materials.texturePrimary, materials);
    final Color tint = spec.tint ??
        (palette.isDark
            ? Color.lerp(palette.accent, const Color(0xFF0B4F6C), 0.35)!
            : palette.accent);
    if (!materials.shaderPrimary) {
      if (tex == null) {
        return FlatStudioSkin(palette: palette).buildPrimarySurface(context, spec, child);
      }
      return buildTexturedSurfaceLayer(
        texture: tex,
        radius: spec.radius,
        baseColor: tint,
        overlayTextureOverShader: true,
        baseLayer: FlatStudioSkin(palette: palette)
            .buildPrimarySurface(context, spec, const SizedBox.expand()),
        child: child,
      );
    }
    if (tex != null) {
      return buildTexturedSurfaceLayer(
        texture: tex,
        radius: spec.radius,
        baseColor: tint,
        overlayTextureOverShader: true,
        baseLayer: ShaderSubsurfaceSurface(
          radius: spec.radius,
          tint: tint,
          hovered: spec.hovered,
          pressed: spec.pressed,
          disabled: spec.disabled,
          child: const SizedBox.expand(),
        ),
        child: child,
      );
    }

    return ShaderSubsurfaceSurface(
      radius: spec.radius,
      tint: tint,
      hovered: spec.hovered,
      pressed: spec.pressed,
      disabled: spec.disabled,
      child: child,
    );
  }

  @override
  Widget buildSwitchVisual(BuildContext context, StudioSwitchSpec spec) {
    return IgnorePointer(
      child: Opacity(
        opacity: spec.enabled ? 1.0 : 0.45,
        child: MetaballFluidSwitch(
          value: spec.checked,
          onChanged: (_) {},
          width: spec.width,
          height: spec.height,
        ),
      ),
    );
  }

  @override
  Widget buildIndicatorVisual(BuildContext context, StudioIndicatorSpec spec) {
    final accent = spec.accentColor ?? palette.accent;
    final radius = spec.shape == StudioIndicatorShape.radio ? 999.0 : 5.5;

    if (!spec.active) {
      return SizedBox(
        width: spec.size,
        height: spec.size,
        child: RecessedWellSurface(
          radius: radius,
          padding: EdgeInsets.zero,
          baseColor: palette.wellSurface,
          borderColor: spec.hovered && !spec.disabled ? accent : palette.border,
          accentOverride: accent,
          depth: 1.0,
          child: const SizedBox.expand(),
        ),
      );
    }

    final Color tint = palette.isDark
        ? Color.lerp(accent, const Color(0xFF0B4F6C), 0.30)!
        : accent;
    final Widget mark = spec.shape == StudioIndicatorShape.radio
        ? Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(color: Color(0xFFFFFFFF), shape: BoxShape.circle),
          )
        : Icon(
            spec.indeterminate ? LucideIcons.minus : LucideIcons.check,
            size: 13,
            color: const Color(0xFFFFFFFF),
          );

    return SizedBox(
      width: spec.size,
      height: spec.size,
      child: ShaderSubsurfaceSurface(
        radius: radius,
        tint: tint,
        hovered: spec.hovered,
        pressed: spec.pressed,
        disabled: spec.disabled,
        child: Center(child: mark),
      ),
    );
  }

  @override
  Widget buildDivider(BuildContext context, StudioDividerSpec spec) {
    if (spec.direction == Axis.horizontal && spec.ornamentIndex != null) {
      return OrnamentalDivider(
        crestSpec: kDividerCrests[spec.ornamentIndex! % kDividerCrests.length],
        primaryColor: palette.ink,
        accentColor: spec.accentColor ?? palette.accent,
        finish: svgFinish,
        isDarkOverride: palette.isDark,
      );
    }
    return FlatStudioSkin(palette: palette).buildDivider(context, spec);
  }

  @override
  Widget buildChromeBar(BuildContext context, StudioChromeSpec spec, Widget child) {
    if (_useMoodGlass) {
      final depth = StudioSurfaceNestingScope.depthOf(context);
      final base = spec.surfaceColor ?? palette.surface;
      final alpha = base.a < 0.99 ? base.a : (palette.isDark ? 0.62 : 0.72);
      final tinted = _moodSurfaceTint(base, isWell: false).withValues(alpha: alpha);
      final surface = Container(
        width: spec.width,
        padding: spec.padding,
        decoration: BoxDecoration(
          color: tinted,
          border: spec.border,
        ),
        child: StudioSurfaceNestingScope(depth: depth + 1, child: child),
      );
      if (!useBackdropBlur) return surface;
      return ClipRect(
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: spec.blurSigma, sigmaY: spec.blurSigma),
          child: surface,
        ),
      );
    }
    final bool blur = useBackdropBlur && (ShaderScope.maybeOf(context)?.enabled ?? true);
    final base = spec.surfaceColor ?? palette.surface;
    final tint = base.withValues(
      alpha: blur ? (palette.isDark ? 0.78 : 0.84) : (palette.isDark ? 0.90 : 0.92),
    );

    final Widget surface = Container(
      width: spec.width,
      padding: spec.padding,
      decoration: BoxDecoration(
        color: blur ? null : tint,
        border: spec.border,
        gradient: blur
            ? LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color.lerp(tint, const Color(0xFFFFFFFF), palette.isDark ? 0.04 : 0.16)!,
                  tint,
                ],
              )
            : null,
      ),
      child: child,
    );

    if (!blur) return surface;
    return ClipRect(
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: spec.blurSigma, sigmaY: spec.blurSigma),
        child: surface,
      ),
    );
  }

  @override
  Widget buildEmblem(BuildContext context, StudioEmblemSpec spec) {
    final seal = kEnterpriseSeals.firstWhere(
      (item) => item.id == spec.emblemId,
      orElse: () => kEnterpriseSeals.first,
    );
    return KernelSvgSeal(
      spec: seal,
      size: spec.size,
      primaryColor: palette.ink,
      accentColor: spec.accentColor ?? palette.accent,
      finish: svgFinish,
      isDarkOverride: palette.isDark,
    );
  }

  @override
  Widget buildBackdrop(BuildContext context, StudioBackdropSpec spec, Widget child) {
    final pattern = kAllPatterns.firstWhere(
      (item) => item.id == spec.patternId,
      orElse: () => kAllPatterns.first,
    );
    final ambient = switch (spec.ambientKind) {
      StudioAmbientKind.none => AmbientWashMode.pure,
      StudioAmbientKind.mica => AmbientWashMode.mica,
      StudioAmbientKind.aurora => AmbientWashMode.aurora,
    };
    return TactileTextureBackdrop(
      spec: pattern,
      baseColor: spec.baseColor,
      mode: spec.useRelief ? TactileRenderMode.glslRelief : TactileRenderMode.softLight,
      ambientMode: ambient,
      strength: spec.strength,
      child: child,
    );
  }
}
