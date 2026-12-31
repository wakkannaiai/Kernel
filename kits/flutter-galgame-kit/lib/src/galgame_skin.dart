import 'dart:ui' as ui;
import 'package:flutter/widgets.dart';
import 'package:flutter_fluent_studio_kit/flutter_fluent_studio_kit.dart';
import 'package:flutter_svg_kit/flutter_svg_kit.dart';
import 'package:flutter_texture_kit/flutter_texture_kit.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'galgame_presets.dart';

/// Concrete DIP [StudioSkin] adapter for soft pastel acrylic, watercolor
/// stationery, and stained-glass cinematic ADV styling.
class GalgameSkin implements StudioSkin {
  const GalgameSkin({required this.config});

  final GalgameThemeConfig config;

  @override
  StudioSkinPalette get palette => config.palette;

  @override
  StudioSurfaceShape get defaultShape => StudioSurfaceShape.rounded;

  @override
  bool get primaryPrefersLightInk => palette.accent.computeLuminance() < 0.48;

  @override
  bool get controlUsesPaletteInk => true;

  @override
  Widget buildCardSurface(BuildContext context, StudioCardSpec spec, Widget child) {
    final accent = spec.accentColor ?? palette.accent;
    final hi = spec.selected || spec.beamHighlight;
    final bg = (spec.backgroundColor ?? palette.surface)
        .withValues(alpha: palette.isDark ? 0.80 : 0.86);

    Widget box = ClipRRect(
      borderRadius: BorderRadius.circular(spec.radius + 4),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: spec.padding,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(spec.radius + 4),
            border: Border.all(
              color: hi ? accent : (spec.borderColor ?? palette.border),
              width: hi ? 1.6 : 1.15,
            ),
            boxShadow: [
              BoxShadow(
                color: accent.withValues(alpha: palette.isDark ? 0.16 : 0.10),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );

    if (spec.cornerOrnament) {
      box = CornerOrnamentFrame(
        cornerSpec: config.cornerOrnament,
        primaryColor: palette.ink,
        accentColor: accent,
        cornerSize: 20,
        inset: 4,
        finish: config.svgFinish,
        isDarkOverride: palette.isDark,
        child: box,
      );
    }
    return box;
  }

  @override
  Widget buildWellSurface(BuildContext context, StudioWellSpec spec, Widget child) {
    final base = spec.backgroundColor ?? palette.wellSurface;
    return Container(
      padding: spec.padding,
      decoration: BoxDecoration(
        color: base.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(spec.radius + 2),
        border: Border.all(color: spec.borderColor ?? palette.border, width: 1.0),
      ),
      child: child,
    );
  }

  @override
  Widget buildControlSurface(BuildContext context, StudioControlSpec spec, Widget child) {
    final accent = spec.accentColor ?? palette.accent;
    final showFill = spec.selected || !spec.hoverOnlySurface || spec.hovered || spec.pressed;
    if (!showFill && !spec.outlined) return child;
    final fill = spec.outlined
        ? (spec.hovered ? accent.withValues(alpha: 0.10) : const Color(0x00000000))
        : (spec.selected
            ? Color.lerp(palette.surface, accent, palette.isDark ? 0.25 : 0.14)!
            : (spec.baseColor ?? palette.surface).withValues(alpha: 0.90));
    return AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(spec.radius + 6),
        border: Border.all(
          color: spec.selected || spec.outlined || spec.hovered
              ? accent.withValues(alpha: spec.disabled ? 0.35 : 0.78)
              : palette.border,
          width: spec.selected ? 1.4 : 1.1,
        ),
      ),
      child: child,
    );
  }

  @override
  Widget buildPrimarySurface(BuildContext context, StudioPrimarySpec spec, Widget child) {
    final base = spec.tint ?? palette.accent;
    final fill = spec.disabled
        ? Color.lerp(base, palette.surface, 0.5)!
        : (spec.pressed
            ? Color.lerp(base, const Color(0xFF000000), 0.12)!
            : (spec.hovered ? Color.lerp(base, const Color(0xFFFFFFFF), 0.12)! : base));
    return AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color.lerp(fill, const Color(0xFFFFFFFF), 0.22)!, fill],
        ),
        borderRadius: BorderRadius.circular(spec.radius + 6),
        border: Border.all(color: Color.lerp(fill, const Color(0xFFFFFFFF), 0.45)!, width: 1.0),
      ),
      child: child,
    );
  }

  @override
  Widget buildSwitchVisual(BuildContext context, StudioSwitchSpec spec) {
    final knob = spec.height - 6.0;
    return Opacity(
      opacity: spec.enabled ? 1.0 : 0.45,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        width: spec.width,
        height: spec.height,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: spec.checked ? palette.accent : palette.wellSurface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: spec.checked ? palette.accent : palette.border),
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOutBack,
          alignment: spec.checked ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: knob,
            height: knob,
            decoration: const BoxDecoration(color: Color(0xFFFFFFFF), shape: BoxShape.circle),
          ),
        ),
      ),
    );
  }

  @override
  Widget buildIndicatorVisual(BuildContext context, StudioIndicatorSpec spec) {
    final accent = spec.accentColor ?? palette.accent;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      width: spec.size,
      height: spec.size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: spec.active ? accent : palette.wellSurface,
        borderRadius: BorderRadius.circular(spec.shape == StudioIndicatorShape.radio ? 999 : 6),
        border: Border.all(color: spec.active ? accent : palette.border, width: 1.3),
      ),
      child: spec.active
          ? Icon(
              spec.shape == StudioIndicatorShape.radio
                  ? LucideIcons.heart
                  : (spec.indeterminate ? LucideIcons.minus : LucideIcons.check),
              size: 11,
              color: const Color(0xFFFFFFFF),
            )
          : null,
    );
  }

  @override
  Widget buildDivider(BuildContext context, StudioDividerSpec spec) {
    if (spec.direction == Axis.horizontal) {
      return OrnamentalDivider(
        crestSpec: config.dividerCrest,
        primaryColor: palette.ink,
        accentColor: spec.accentColor ?? palette.accent,
        finish: config.svgFinish,
        isDarkOverride: palette.isDark,
      );
    }
    return Container(width: spec.thickness, height: spec.size ?? 24.0, color: palette.border);
  }

  @override
  Widget buildChromeBar(BuildContext context, StudioChromeSpec spec, Widget child) {
    return Container(
      width: spec.width,
      padding: spec.padding,
      decoration: BoxDecoration(
        color: (spec.surfaceColor ?? palette.surface).withValues(alpha: 0.88),
        border: spec.border ?? Border(bottom: BorderSide(color: palette.border)),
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
