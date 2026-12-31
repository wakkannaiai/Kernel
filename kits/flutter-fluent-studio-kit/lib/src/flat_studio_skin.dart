import 'package:fluent_ui/fluent_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'studio_skin.dart';

/// Zero-dependency pure Flutter [StudioSkin] implementation providing crisp
/// WCAG-safe surfaces, smooth transitions, and subtle elevation with zero shaders.
class FlatStudioSkin implements StudioSkin {
  const FlatStudioSkin({this.palette = StudioSkinPalette.light});

  @override
  final StudioSkinPalette palette;

  @override
  StudioSurfaceShape get defaultShape => StudioSurfaceShape.rounded;

  @override
  bool get primaryPrefersLightInk => palette.accent.computeLuminance() < 0.42;

  @override
  bool get controlUsesPaletteInk => true;

  @override
  Widget buildCardSurface(BuildContext context, StudioCardSpec spec, Widget child) {
    final accent = spec.accentColor ?? palette.accent;
    final bool highlight = spec.selected || spec.beamHighlight;
    final borderColor = highlight
        ? accent
        : (spec.borderColor ?? palette.border);
    final bg = spec.backgroundColor ?? palette.surface;

    final effectiveBorderWidth = highlight ? 1.6 : spec.borderWidth;
    return Container(
      padding: spec.padding,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(spec.radius),
        border: effectiveBorderWidth > 0
            ? Border.all(
                color: borderColor,
                width: effectiveBorderWidth,
              )
            : null,
        boxShadow: spec.elevated
            ? [
                BoxShadow(
                  color: Color(palette.isDark ? 0x30000000 : 0x0C000000),
                  blurRadius: highlight ? 12 : 8,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: child,
    );
  }

  @override
  Widget buildWellSurface(BuildContext context, StudioWellSpec spec, Widget child) {
    final rawBase = spec.backgroundColor ?? palette.wellSurface;
    final base = rawBase.a < 0.99
        ? Color.alphaBlend(rawBase, palette.surface)
        : rawBase;
    final border = spec.borderColor ?? palette.border;

    if (spec.isInput) {
      return Container(
        padding: spec.padding,
        decoration: BoxDecoration(
          color: base,
          borderRadius: BorderRadius.circular(spec.radius),
          border: Border.all(color: border),
        ),
        child: child,
      );
    }

    return Container(
      padding: spec.padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(spec.radius),
        border: Border.all(color: border),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(base, const Color(0xFF000000), palette.isDark ? 0.12 : 0.015)!,
            base,
          ],
        ),
      ),
      child: child,
    );
  }

  @override
  Widget buildControlSurface(BuildContext context, StudioControlSpec spec, Widget child) {
    final accent = spec.accentColor ?? palette.accent;
    final bool activeFill =
        spec.selected || !spec.hoverOnlySurface || spec.hovered || spec.pressed;

    Color bg = const Color(0x00000000);
    if (spec.outlined) {
      if (spec.pressed) {
        bg = accent.withValues(alpha: palette.isDark ? 0.22 : 0.14);
      } else if (spec.hovered) {
        bg = accent.withValues(alpha: palette.isDark ? 0.12 : 0.07);
      }
    } else if (activeFill) {
      final base = spec.selected
          ? Color.lerp(palette.surface, accent, palette.isDark ? 0.22 : 0.12)!
          : (spec.baseColor ?? palette.surface);
      if (spec.pressed) {
        bg = Color.lerp(base, palette.ink, 0.08)!;
      } else if (spec.hovered) {
        bg = Color.lerp(base, palette.ink, 0.04)!;
      } else {
        bg = base;
      }
    }

    Border? border;
    if (spec.outlined) {
      border = Border.all(
        color: spec.disabled
            ? palette.border
            : accent.withValues(alpha: spec.hovered ? 0.85 : 0.58),
        width: 1.2,
      );
    } else if (activeFill) {
      final borderCol = spec.selected
          ? accent.withValues(alpha: 0.65)
          : (spec.hovered ? accent.withValues(alpha: 0.45) : palette.border);
      border = Border.all(color: borderCol);
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      decoration: BoxDecoration(
        color: spec.disabled && !spec.outlined ? bg.withValues(alpha: 0.55) : bg,
        borderRadius: BorderRadius.circular(spec.radius),
        border: border,
      ),
      child: child,
    );
  }

  @override
  Widget buildPrimarySurface(BuildContext context, StudioPrimarySpec spec, Widget child) {
    final base = spec.tint ?? palette.accent;
    Color fill = base;
    if (spec.disabled) {
      fill = Color.lerp(base, palette.surface, 0.55)!;
    } else if (spec.pressed) {
      fill = Color.lerp(base, const Color(0xFF000000), 0.14)!;
    } else if (spec.hovered) {
      fill = Color.lerp(base, const Color(0xFFFFFFFF), 0.10)!;
    }
    return AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(spec.radius),
      ),
      child: child,
    );
  }

  @override
  Widget buildSwitchVisual(BuildContext context, StudioSwitchSpec spec) {
    final knobSize = spec.height - 6.0;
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
          border: Border.all(
            color: spec.checked ? palette.accent : palette.border,
          ),
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOutCubic,
          alignment: spec.checked ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: knobSize,
            height: knobSize,
            decoration: BoxDecoration(
              color: spec.checked
                  ? (primaryPrefersLightInk ? const Color(0xFFFFFFFF) : const Color(0xFF0F172A))
                  : palette.muted,
              shape: BoxShape.circle,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget buildIndicatorVisual(BuildContext context, StudioIndicatorSpec spec) {
    final accent = spec.accentColor ?? palette.accent;
    final radius = spec.shape == StudioIndicatorShape.radio ? 999.0 : 5.5;
    final onFill = accent.computeLuminance() < 0.42
        ? const Color(0xFFFFFFFF)
        : const Color(0xFF0F172A);

    Widget? mark;
    if (spec.active) {
      if (spec.shape == StudioIndicatorShape.radio) {
        mark = Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: onFill, shape: BoxShape.circle),
        );
      } else {
        mark = Icon(
          spec.indeterminate ? LucideIcons.minus : LucideIcons.check,
          size: 13,
          color: onFill,
        );
      }
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      width: spec.size,
      height: spec.size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: spec.active
            ? (spec.disabled ? palette.border : accent)
            : palette.wellSurface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: spec.active
              ? (spec.disabled ? palette.border : accent)
              : (spec.hovered && !spec.disabled ? accent : palette.border),
        ),
      ),
      child: mark,
    );
  }

  @override
  Widget buildDivider(BuildContext context, StudioDividerSpec spec) {
    final accent = spec.accentColor ?? palette.accent;
    final edge = palette.border.withValues(alpha: 0.0);
    final mid = palette.border.withValues(alpha: palette.isDark ? 0.95 : 0.85);
    final bool isHoriz = spec.direction == Axis.horizontal;

    return Container(
      width: isHoriz ? (spec.size ?? double.infinity) : spec.thickness,
      height: isHoriz ? spec.thickness : (spec.size ?? 24.0),
      margin: spec.margin ?? EdgeInsets.zero,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: isHoriz ? Alignment.centerLeft : Alignment.topCenter,
          end: isHoriz ? Alignment.centerRight : Alignment.bottomCenter,
          colors: [edge, mid, Color.lerp(mid, accent, 0.25)!, mid, edge],
        ),
      ),
    );
  }

  @override
  Widget buildChromeBar(BuildContext context, StudioChromeSpec spec, Widget child) {
    final base = spec.surfaceColor ?? palette.surface;
    return Container(
      width: spec.width,
      padding: spec.padding,
      decoration: BoxDecoration(
        color: base.withValues(alpha: palette.isDark ? 0.90 : 0.92),
        border: spec.border,
      ),
      child: child,
    );
  }

  @override
  Widget buildEmblem(BuildContext context, StudioEmblemSpec spec) {
    final accent = spec.accentColor ?? palette.accent;
    return Container(
      width: spec.size,
      height: spec.size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: accent.withValues(alpha: palette.isDark ? 0.20 : 0.12),
        borderRadius: BorderRadius.circular(spec.size * 0.28),
        border: Border.all(color: accent.withValues(alpha: 0.6)),
      ),
      child: Container(
        width: spec.size * 0.34,
        height: spec.size * 0.34,
        decoration: BoxDecoration(
          color: palette.ink,
          borderRadius: BorderRadius.circular(spec.size * 0.08),
        ),
      ),
    );
  }

  @override
  Widget buildBackdrop(BuildContext context, StudioBackdropSpec spec, Widget child) {
    return ColoredBox(color: spec.baseColor, child: child);
  }
}
