import 'package:flutter/widgets.dart';
import 'package:flutter_fluent_studio_kit/flutter_fluent_studio_kit.dart';
import 'package:flutter_shader_kit/flutter_shader_kit.dart';
import 'package:flutter_svg_kit/flutter_svg_kit.dart';
import 'package:flutter_texture_kit/flutter_texture_kit.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'game_shapes_and_frames.dart';
import 'game_skin_presets.dart';

/// Concrete DIP [StudioSkin] adapter turning all 28 `flutter_fluent_studio_kit`
/// controls into game / anime-gacha (二游) styled HUD controls without modifying them.
class GameStudioSkin implements StudioSkin {
  const GameStudioSkin({required this.config});

  final GameThemeConfig config;

  @override
  StudioSkinPalette get palette => config.palette;

  @override
  StudioSurfaceShape get defaultShape => config.shape;

  @override
  bool get primaryPrefersLightInk => palette.accent.computeLuminance() < 0.42;

  @override
  bool get controlUsesPaletteInk => true;

  @override
  Widget buildCardSurface(BuildContext context, StudioCardSpec spec, Widget child) {
    final accent = spec.accentColor ?? palette.accent;
    final bool hi = spec.selected || spec.beamHighlight;

    Widget surface = NineSliceGameFrame(
      style: config.frameStyle,
      fillColor: spec.backgroundColor ?? palette.surface,
      borderColor: spec.borderColor ?? palette.border,
      accentColor: accent,
      secondaryAccent: config.secondaryAccent,
      padding: spec.padding,
      borderWidth: spec.borderWidth,
      highlighted: hi,
      child: child,
    );

    if (spec.beamHighlight) {
      surface = ClipPath(
        clipper: GameContourClipper(shape: spec.shape ?? config.shape, chamfer: 11.0),
        child: ConicBeamBorder(
          radius: 0,
          padding: EdgeInsets.zero,
          accentOverride: accent,
          surfaceColor: spec.backgroundColor ?? palette.surface,
          child: surface,
        ),
      );
    }

    if (spec.cornerOrnament) {
      surface = CornerOrnamentFrame(
        cornerSpec: config.cornerOrnament,
        primaryColor: palette.ink,
        accentColor: accent,
        cornerSize: 18,
        inset: 3,
        finish: config.svgFinish,
        isDarkOverride: palette.isDark,
        child: surface,
      );
    }
    return surface;
  }

  @override
  Widget buildWellSurface(BuildContext context, StudioWellSpec spec, Widget child) {
    final raw = spec.backgroundColor ?? palette.wellSurface;
    final base = raw.a < 0.99 ? Color.alphaBlend(raw, palette.surface) : raw;
    return ClipPath(
      clipper: GameContourClipper(
        shape: spec.shape ?? config.shape,
        chamfer: 7.0,
        skewRatio: 0.06,
      ),
      child: RecessedWellSurface(
        radius: 0,
        padding: spec.padding,
        baseColor: base,
        borderColor: spec.borderColor ?? palette.border,
        accentOverride: spec.accentColor ?? palette.accent,
        depth: spec.depth,
        child: child,
      ),
    );
  }

  @override
  Widget buildControlSurface(BuildContext context, StudioControlSpec spec, Widget child) {
    final accent = spec.accentColor ?? palette.accent;
    final bool activeFill =
        spec.selected || !spec.hoverOnlySurface || spec.hovered || spec.pressed;
    if (!activeFill && !spec.outlined) return child;

    Color base = spec.outlined
        ? (spec.hovered
            ? Color.lerp(palette.surface, accent, palette.isDark ? 0.18 : 0.10)!
            : palette.surface.withValues(alpha: 0.0))
        : (spec.selected
            ? Color.lerp(palette.surface, accent, palette.isDark ? 0.24 : 0.16)!
            : (spec.baseColor ?? palette.surface));
    if (spec.pressed) {
      base = Color.lerp(base, accent, 0.22)!;
    } else if (spec.hovered && !spec.outlined) {
      base = Color.lerp(base, accent, 0.10)!;
    }
    if (spec.disabled) {
      base = base.withValues(alpha: 0.45);
    }

    return NineSliceGameFrame(
      style: config.frameStyle,
      fillColor: base,
      borderColor: spec.outlined
          ? accent.withValues(alpha: spec.disabled ? 0.35 : 0.85)
          : (spec.selected || spec.hovered ? accent : palette.border),
      accentColor: accent,
      secondaryAccent: config.secondaryAccent,
      padding: EdgeInsets.zero,
      borderWidth: spec.selected || spec.outlined ? 1.4 : 1.1,
      highlighted: spec.selected || (spec.hovered && !spec.disabled),
      compact: true,
      child: child,
    );
  }

  @override
  Widget buildPrimarySurface(BuildContext context, StudioPrimarySpec spec, Widget child) {
    final Color base = spec.tint ?? palette.accent;
    Color fill = base;
    if (spec.disabled) {
      fill = Color.lerp(base, palette.surface, 0.58)!;
    } else if (spec.pressed) {
      fill = Color.lerp(base, const Color(0xFF000000), 0.16)!;
    } else if (spec.hovered) {
      fill = Color.lerp(base, const Color(0xFFFFFFFF), 0.14)!;
    }
    return NineSliceGameFrame(
      style: config.frameStyle,
      fillColor: fill,
      borderColor: Color.lerp(fill, const Color(0xFFFFFFFF), 0.42)!,
      accentColor: config.secondaryAccent,
      secondaryAccent: fill,
      padding: EdgeInsets.zero,
      borderWidth: 1.3,
      highlighted: spec.hovered && !spec.disabled,
      compact: true,
      child: child,
    );
  }

  @override
  Widget buildSwitchVisual(BuildContext context, StudioSwitchSpec spec) {
    final Color accent = palette.accent;
    final knobW = spec.height - 6.0;
    final onInk = primaryPrefersLightInk ? const Color(0xFFFFFFFF) : const Color(0xFF0E1116);
    return Opacity(
      opacity: spec.enabled ? 1.0 : 0.45,
      child: ClipPath(
        clipper: GameContourClipper(shape: config.shape, chamfer: 5.0, skewRatio: 0.2),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          width: spec.width,
          height: spec.height,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: spec.checked ? accent : palette.wellSurface,
            border: Border.all(color: spec.checked ? accent : palette.border, width: 1.3),
          ),
          child: AnimatedAlign(
            duration: const Duration(milliseconds: 140),
            curve: Curves.easeOutBack,
            alignment: spec.checked ? Alignment.centerRight : Alignment.centerLeft,
            child: ClipPath(
              clipper: GameContourClipper(shape: config.shape, chamfer: 3.5, skewRatio: 0.18),
              child: Container(
                width: knobW,
                height: knobW,
                color: spec.checked ? onInk : palette.muted,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget buildIndicatorVisual(BuildContext context, StudioIndicatorSpec spec) {
    final accent = spec.accentColor ?? palette.accent;
    final onInk = accent.computeLuminance() < 0.42
        ? const Color(0xFFFFFFFF)
        : const Color(0xFF0E1116);
    final StudioSurfaceShape indShape = spec.shape == StudioIndicatorShape.radio
        ? StudioSurfaceShape.ornate
        : config.shape;

    Widget? mark;
    if (spec.active) {
      mark = spec.shape == StudioIndicatorShape.radio
          ? Transform.rotate(
              angle: 0.7854,
              child: Container(width: 7, height: 7, color: onInk),
            )
          : Icon(
              spec.indeterminate ? LucideIcons.minus : LucideIcons.check,
              size: 13,
              color: onInk,
            );
    }

    return ClipPath(
      clipper: GameContourClipper(shape: indShape, chamfer: 4.5, skewRatio: 0.12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        width: spec.size,
        height: spec.size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: spec.active
              ? (spec.disabled ? palette.border : accent)
              : palette.wellSurface,
          border: Border.all(
            color: spec.active
                ? accent
                : (spec.hovered && !spec.disabled ? accent : palette.border),
            width: 1.4,
          ),
        ),
        child: mark,
      ),
    );
  }

  @override
  Widget buildDivider(BuildContext context, StudioDividerSpec spec) {
    if (spec.direction == Axis.horizontal) {
      return OrnamentalDivider(
        crestSpec: spec.ornamentIndex != null
            ? kGameDividerCrests[spec.ornamentIndex! % kGameDividerCrests.length]
            : config.dividerCrest,
        primaryColor: palette.ink,
        accentColor: spec.accentColor ?? palette.accent,
        finish: config.svgFinish,
        isDarkOverride: palette.isDark,
      );
    }
    return Container(
      width: spec.thickness,
      height: spec.size ?? 24.0,
      margin: spec.margin,
      color: palette.border,
    );
  }

  @override
  Widget buildChromeBar(BuildContext context, StudioChromeSpec spec, Widget child) {
    return Container(
      width: spec.width,
      padding: spec.padding,
      decoration: BoxDecoration(
        color: (spec.surfaceColor ?? palette.surface).withValues(alpha: 0.94),
        border: spec.border ??
            Border(bottom: BorderSide(color: palette.accent.withValues(alpha: 0.65), width: 1.6)),
      ),
      child: child,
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
      finish: config.svgFinish,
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
