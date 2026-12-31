import 'package:fluent_ui/fluent_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'studio_buttons.dart';
import 'studio_skin.dart';
import 'studio_surfaces.dart';

/// Wraps Fluent UI's real [Slider] inside a [StudioWell] tray with palette tokens,
/// preserving drag gestures, divisions, tooltips, and keyboard arrow control.
class StudioSlider extends StatelessWidget {
  const StudioSlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.onChangeStart,
    this.onChangeEnd,
    this.min = 0.0,
    this.max = 100.0,
    this.divisions,
    this.style,
    this.label,
    this.focusNode,
    this.vertical = false,
    this.autofocus = false,
    this.mouseCursor = MouseCursor.defer,
  });

  final double value;
  final ValueChanged<double>? onChanged;
  final ValueChanged<double>? onChangeStart;
  final ValueChanged<double>? onChangeEnd;
  final double min;
  final double max;
  final int? divisions;
  final SliderThemeData? style;
  final String? label;
  final FocusNode? focusNode;
  final bool vertical;
  final bool autofocus;
  final MouseCursor mouseCursor;

  @override
  Widget build(BuildContext context) {
    final p = StudioSkinScope.of(context).palette;
    final baseTheme = SliderThemeData(
      useThumbBall: true,
      trackHeight: const WidgetStatePropertyAll<double>(5.0),
      activeColor: WidgetStatePropertyAll<Color>(p.accent),
      inactiveColor: WidgetStatePropertyAll<Color>(
        p.border.withValues(alpha: p.isDark ? 0.9 : 0.95),
      ),
      thumbColor: WidgetStatePropertyAll<Color>(
        p.isDark ? p.ink : p.accent,
      ),
      labelBackgroundColor: p.isDark ? const Color(0xFF1F2735) : p.ink,
      labelForegroundColor: const Color(0xFFFFFFFF),
    ).merge(style);

    return StudioWell(
      padding: EdgeInsets.symmetric(
        horizontal: vertical ? 6 : 12,
        vertical: vertical ? 10 : 6,
      ),
      borderRadius: BorderRadius.circular(999),
      depth: 0.75,
      child: SliderTheme(
        data: baseTheme,
        child: Slider(
          value: value,
          onChanged: onChanged,
          onChangeStart: onChangeStart,
          onChangeEnd: onChangeEnd,
          min: min,
          max: max,
          divisions: divisions,
          label: label,
          focusNode: focusNode,
          vertical: vertical,
          autofocus: autofocus,
          mouseCursor: mouseCursor,
        ),
      ),
    );
  }
}

/// Progress bar pairing a [StudioWell] groove with a [StudioSkin] primary fill.
class StudioProgressBar extends StatefulWidget {
  const StudioProgressBar({
    super.key,
    this.value,
    this.strokeWidth = 7.0,
    this.semanticLabel,
    this.backgroundColor,
    this.activeColor,
    this.radius = 999.0,
    this.animate,
  }) : assert(value == null || (value >= 0 && value <= 100));

  final double? value;
  final double strokeWidth;
  final String? semanticLabel;
  final Color? backgroundColor;
  final Color? activeColor;
  final double radius;
  final bool? animate;

  @override
  State<StudioProgressBar> createState() => _StudioProgressBarState();
}

class _StudioProgressBarState extends State<StudioProgressBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
    value: 0.35,
  );

  void _syncAnim(bool shouldAnimate) {
    if (shouldAnimate && !_anim.isAnimating) {
      _anim.repeat();
    } else if (!shouldAnimate && _anim.isAnimating) {
      _anim.stop();
    }
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final skin = StudioSkinScope.of(context);
    final bool isIndeterminate = widget.value == null;
    final bool allowAnim = widget.animate ??
        (MediaQuery.maybeDisableAnimationsOf(context) != true);
    _syncAnim(isIndeterminate && allowAnim);

    final Widget fill = skin.buildPrimarySurface(
      context,
      StudioPrimarySpec(radius: widget.radius, tint: widget.activeColor),
      const SizedBox.expand(),
    );

    return Semantics(
      label: widget.semanticLabel,
      value: widget.value != null ? '${widget.value!.round()}%' : null,
      child: SizedBox(
        height: widget.strokeWidth,
        width: double.infinity,
        child: StudioWell(
          borderRadius: BorderRadius.circular(widget.radius),
          padding: EdgeInsets.zero,
          backgroundColor: widget.backgroundColor,
          depth: 0.9,
          child: isIndeterminate
              ? AnimatedBuilder(
                  animation: _anim,
                  builder: (_, _) {
                    final alignX = -1.4 + _anim.value * 2.8;
                    return Align(
                      alignment: Alignment(alignX, 0),
                      child: FractionallySizedBox(
                        widthFactor: 0.32,
                        heightFactor: 1.0,
                        child: fill,
                      ),
                    );
                  },
                )
              : Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: (widget.value! / 100.0).clamp(0.0, 1.0),
                    heightFactor: 1.0,
                    child: fill,
                  ),
                ),
        ),
      ),
    );
  }
}

/// LSP-compliant [InfoBar] subclass rendered inside [StudioCard] with semantic tints.
class StudioInfoBar extends InfoBar {
  const StudioInfoBar({
    required super.title,
    super.key,
    super.content,
    super.action,
    super.severity = InfoBarSeverity.info,
    super.style,
    super.isLong = false,
    super.onClose,
    super.isIconVisible = true,
    this.beamHighlight,
  });

  final bool? beamHighlight;

  Color _severityColor(StudioSkinPalette p) {
    switch (severity) {
      case InfoBarSeverity.success:
        return p.positive;
      case InfoBarSeverity.warning:
        return p.warning;
      case InfoBarSeverity.error:
        return p.danger;
      case InfoBarSeverity.info:
        return p.accent;
    }
  }

  IconData _severityIcon() {
    switch (severity) {
      case InfoBarSeverity.success:
        return LucideIcons.circleCheck;
      case InfoBarSeverity.warning:
        return LucideIcons.triangleAlert;
      case InfoBarSeverity.error:
        return LucideIcons.circleX;
      case InfoBarSeverity.info:
        return LucideIcons.info;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = StudioSkinScope.of(context).palette;
    final sev = _severityColor(p);
    final bool useBeam = beamHighlight ??
        (severity == InfoBarSeverity.error || severity == InfoBarSeverity.warning);
    final Color bg = Color.lerp(p.surface, sev, p.isDark ? 0.18 : 0.09)!;

    final Widget textBlock = isLong
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              DefaultTextStyle.merge(
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: p.ink),
                child: title,
              ),
              if (content != null) ...[
                const SizedBox(height: 4),
                DefaultTextStyle.merge(
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, color: p.inkSecondary, height: 1.4),
                  child: content!,
                ),
              ],
              if (action != null) ...[const SizedBox(height: 8), action!],
            ],
          )
        : Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              DefaultTextStyle.merge(
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: p.ink),
                child: title,
              ),
              if (content != null)
                DefaultTextStyle.merge(
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, color: p.inkSecondary),
                  child: content!,
                ),
              ?action,
            ],
          );

    return StudioCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      borderRadius: BorderRadius.circular(10),
      backgroundColor: bg,
      borderColor: sev.withValues(alpha: 0.45),
      accentColor: sev,
      beamHighlight: useBeam,
      child: Row(
        crossAxisAlignment: isLong ? CrossAxisAlignment.start : CrossAxisAlignment.center,
        children: [
          if (isIconVisible) ...[
            Icon(_severityIcon(), size: 16, color: sev),
            const SizedBox(width: 10),
          ],
          Expanded(child: textBlock),
          if (onClose != null) ...[
            const SizedBox(width: 8),
            StudioIconButton(
              icon: Icon(LucideIcons.x, size: 14, color: p.muted),
              onPressed: onClose,
              accentColor: sev,
            ),
          ],
        ],
      ),
    );
  }
}
