part of 'studio_skin.dart';

class _DefaultFlatSkin implements StudioSkin {
  const _DefaultFlatSkin(this.palette);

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
    final borderCol = spec.selected || spec.beamHighlight
        ? accent
        : (spec.borderColor ?? palette.border);
    final effectiveBorderWidth =
        spec.selected || spec.beamHighlight ? 1.6 : spec.borderWidth;
    return Container(
      padding: spec.padding,
      decoration: BoxDecoration(
        color: spec.backgroundColor ?? palette.surface,
        borderRadius: BorderRadius.circular(spec.radius),
        border: effectiveBorderWidth > 0
            ? Border.all(
                color: borderCol,
                width: effectiveBorderWidth,
              )
            : null,
      ),
      child: child,
    );
  }

  @override
  Widget buildWellSurface(BuildContext context, StudioWellSpec spec, Widget child) {
    final raw = spec.backgroundColor ?? palette.wellSurface;
    final base = raw.a < 0.99 ? Color.alphaBlend(raw, palette.surface) : raw;
    return Container(
      padding: spec.padding,
      decoration: BoxDecoration(
        color: base,
        borderRadius: BorderRadius.circular(spec.radius),
        border: Border.all(color: spec.borderColor ?? palette.border),
      ),
      child: child,
    );
  }

  @override
  Widget buildControlSurface(BuildContext context, StudioControlSpec spec, Widget child) {
    final accent = spec.accentColor ?? palette.accent;
    final showFill = spec.selected || !spec.hoverOnlySurface || spec.hovered || spec.pressed;
    final Color fill = spec.outlined
        ? (spec.hovered ? accent.withValues(alpha: 0.08) : const Color(0x00000000))
        : (showFill ? (spec.baseColor ?? palette.surface) : const Color(0x00000000));
    return Container(
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(spec.radius),
        border: spec.outlined || showFill
            ? Border.all(color: spec.outlined ? accent : palette.border)
            : null,
      ),
      child: child,
    );
  }

  @override
  Widget buildPrimarySurface(BuildContext context, StudioPrimarySpec spec, Widget child) {
    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: spec.tint ?? palette.accent,
        borderRadius: BorderRadius.circular(spec.radius),
      ),
      child: child,
    );
  }

  @override
  Widget buildSwitchVisual(BuildContext context, StudioSwitchSpec spec) {
    return Container(
      width: spec.width,
      height: spec.height,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: spec.checked ? palette.accent : palette.border,
        borderRadius: BorderRadius.circular(999),
      ),
      alignment: spec.checked ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        width: spec.height - 6,
        height: spec.height - 6,
        decoration: const BoxDecoration(color: Color(0xFFFFFFFF), shape: BoxShape.circle),
      ),
    );
  }

  @override
  Widget buildIndicatorVisual(BuildContext context, StudioIndicatorSpec spec) {
    final radius = spec.shape == StudioIndicatorShape.radio ? 999.0 : 5.0;
    return Container(
      width: spec.size,
      height: spec.size,
      decoration: BoxDecoration(
        color: spec.active ? (spec.accentColor ?? palette.accent) : palette.wellSurface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: spec.active ? (spec.accentColor ?? palette.accent) : palette.border),
      ),
    );
  }

  @override
  Widget buildDivider(BuildContext context, StudioDividerSpec spec) {
    final isHoriz = spec.direction == Axis.horizontal;
    return Container(
      width: isHoriz ? (spec.size ?? double.infinity) : spec.thickness,
      height: isHoriz ? spec.thickness : (spec.size ?? 24.0),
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
        color: accent.withValues(alpha: palette.isDark ? 0.18 : 0.10),
        borderRadius: BorderRadius.circular(spec.size * 0.28),
        border: Border.all(color: accent.withValues(alpha: 0.55)),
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
