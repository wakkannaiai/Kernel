import 'dart:math' as math;
import 'package:fluent_ui/fluent_ui.dart';
import 'studio_button_helpers.dart';
import 'studio_buttons.dart';
import 'studio_skin.dart';
import 'studio_surfaces.dart';

/// Wraps Fluent UI's real [AutoSuggestBox] inside a recessed [StudioWell] cavity,
/// preserving autocomplete filtering, overlay list, keyboard navigation, and IME.
class StudioAutoSuggestBox<T> extends StatelessWidget {
  const StudioAutoSuggestBox({
    super.key,
    required this.items,
    this.controller,
    this.onChanged,
    this.onSelected,
    this.onOverlayVisibilityChanged,
    this.itemBuilder,
    this.noResultsFoundBuilder,
    this.sorter,
    this.leadingIcon,
    this.trailingIcon,
    this.clearButtonEnabled = true,
    this.placeholder,
    this.placeholderStyle,
    this.style,
    this.highlightColor,
    this.focusNode,
    this.autofocus = false,
    this.enableKeyboardControls = true,
    this.enabled = true,
    this.maxPopupHeight = kAutoSuggestBoxPopupMaxHeight,
    this.popupDirection = PopupDirection.below,
    this.radius = 7.0,
    this.backgroundColor,
    this.borderColor,
  });

  final List<AutoSuggestBoxItem<T>> items;
  final TextEditingController? controller;
  final OnChangeAutoSuggestBox<T>? onChanged;
  final ValueChanged<AutoSuggestBoxItem<T>>? onSelected;
  final ValueChanged<bool>? onOverlayVisibilityChanged;
  final AutoSuggestBoxItemBuilder<T>? itemBuilder;
  final WidgetBuilder? noResultsFoundBuilder;
  final AutoSuggestBoxSorter<T>? sorter;
  final Widget? leadingIcon;
  final Widget? trailingIcon;
  final bool clearButtonEnabled;
  final String? placeholder;
  final TextStyle? placeholderStyle;
  final TextStyle? style;
  final Color? highlightColor;
  final FocusNode? focusNode;
  final bool autofocus;
  final bool enableKeyboardControls;
  final bool enabled;
  final double maxPopupHeight;
  final PopupDirection popupDirection;
  final double radius;
  final Color? backgroundColor;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    return StudioWell(
      padding: EdgeInsets.zero,
      borderRadius: BorderRadius.circular(radius),
      backgroundColor: backgroundColor,
      borderColor: borderColor,
      depth: 1.15,
      child: AutoSuggestBox<T>(
        items: items,
        controller: controller,
        onChanged: onChanged,
        onSelected: onSelected,
        onOverlayVisibilityChanged: onOverlayVisibilityChanged,
        itemBuilder: itemBuilder,
        noResultsFoundBuilder: noResultsFoundBuilder,
        sorter: sorter,
        leadingIcon: leadingIcon,
        trailingIcon: trailingIcon,
        clearButtonEnabled: clearButtonEnabled,
        placeholder: placeholder,
        placeholderStyle: placeholderStyle,
        style: style,
        highlightColor: highlightColor,
        focusNode: focusNode,
        autofocus: autofocus,
        enableKeyboardControls: enableKeyboardControls,
        enabled: enabled,
        maxPopupHeight: maxPopupHeight,
        popupDirection: popupDirection,
        decoration: kTransparentInputDecoration,
      ),
    );
  }
}

/// LSP-compliant [ToggleButton] subclass switching between [StudioFilledButton]
/// (checked) and [StudioButton] (unchecked) while preserving toggle semantics.
class StudioToggleButton extends ToggleButton {
  const StudioToggleButton({
    required super.checked,
    required super.onChanged,
    super.key,
    super.child,
    super.style,
    super.semanticLabel,
    super.focusNode,
    super.autofocus = false,
    this.radius = 7.0,
    this.accentColor,
  });

  final double radius;
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    final VoidCallback? cb = onChanged == null ? null : () => onChanged!(!checked);
    final Widget inner = Semantics(
      toggled: checked,
      label: semanticLabel,
      child: child ?? const SizedBox.shrink(),
    );

    if (checked) {
      return StudioFilledButton(
        onPressed: cb,
        focusNode: focusNode,
        autofocus: autofocus,
        radius: radius,
        tint: accentColor,
        child: inner,
      );
    }
    return StudioButton(
      onPressed: cb,
      focusNode: focusNode,
      autofocus: autofocus,
      radius: radius,
      accentColor: accentColor,
      child: inner,
    );
  }
}

/// LSP-compliant [InfoBadge] subclass supporting dot, counter, and severity pills
/// rendered through the active [StudioSkin.buildPrimarySurface].
class StudioInfoBadge extends InfoBadge {
  const StudioInfoBadge({
    super.key,
    super.source,
    super.color,
    super.foregroundColor,
    super.severity = InfoBarSeverity.info,
  });

  const StudioInfoBadge.attention({super.key, super.source, super.foregroundColor})
      : super.attention();

  const StudioInfoBadge.informational({super.key, super.source, super.foregroundColor})
      : super.informational();

  const StudioInfoBadge.success({super.key, super.source, super.foregroundColor})
      : super.success();

  const StudioInfoBadge.critical({super.key, super.source, super.foregroundColor})
      : super.critical();

  Color _resolveTint(StudioSkinPalette p) {
    if (color != null) return color!;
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

  @override
  Widget build(BuildContext context) {
    final skin = StudioSkinScope.of(context);
    final tint = _resolveTint(skin.palette);

    if (source == null) {
      return SizedBox(
        width: 8,
        height: 8,
        child: skin.buildPrimarySurface(
          context,
          StudioPrimarySpec(radius: 999, tint: tint),
          const SizedBox.expand(),
        ),
      );
    }

    final Color fg = foregroundColor ??
        (skin.primaryPrefersLightInk || tint.computeLuminance() < 0.42
            ? const Color(0xFFFFFFFF)
            : const Color(0xFF0F172A));

    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
      child: skin.buildPrimarySurface(
        context,
        StudioPrimarySpec(radius: 999, tint: tint),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: DefaultTextStyle.merge(
              style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: fg),
              child: IconTheme.merge(
                data: IconThemeData(color: fg, size: 11),
                child: source!,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Recessed groove circular progress ring with luminous sweep arc and leading dot.
/// Honors `animate` and `MediaQuery.maybeDisableAnimationsOf(context)`.
class StudioProgressRing extends StatefulWidget {
  const StudioProgressRing({
    super.key,
    this.value,
    this.strokeWidth = 4.5,
    this.size = 32.0,
    this.semanticLabel,
    this.backgroundColor,
    this.activeColor,
    this.backwards = false,
    this.animate,
  }) : assert(value == null || (value >= 0 && value <= 100));

  final double? value;
  final double strokeWidth;
  final double size;
  final String? semanticLabel;
  final Color? backgroundColor;
  final Color? activeColor;
  final bool backwards;
  final bool? animate;

  @override
  State<StudioProgressRing> createState() => _StudioProgressRingState();
}

class _StudioProgressRingState extends State<StudioProgressRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  void _syncSpin(bool active) {
    if (active && !_spin.isAnimating) {
      _spin.repeat();
    } else if (!active && _spin.isAnimating) {
      _spin.stop();
    }
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = StudioSkinScope.of(context).palette;
    final bool isIndeterminate = widget.value == null;
    final bool allowAnim = widget.animate ??
        (MediaQuery.maybeDisableAnimationsOf(context) != true);
    _syncSpin(isIndeterminate && allowAnim);

    return Semantics(
      label: widget.semanticLabel,
      value: widget.value != null ? '${widget.value!.round()}%' : null,
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: CustomPaint(
          painter: _RingPainter(
            spin: _spin,
            value: widget.value,
            strokeWidth: widget.strokeWidth,
            trackColor: widget.backgroundColor ?? p.wellSurface,
            borderColor: p.border,
            accentColor: widget.activeColor ?? p.accent,
            backwards: widget.backwards,
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.spin,
    required this.value,
    required this.strokeWidth,
    required this.trackColor,
    required this.borderColor,
    required this.accentColor,
    required this.backwards,
  }) : super(repaint: spin);

  final AnimationController spin;
  final double? value;
  final double strokeWidth;
  final Color trackColor;
  final Color borderColor;
  final Color accentColor;
  final bool backwards;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    if (radius <= 0) return;
    final rect = Rect.fromCircle(center: center, radius: radius);

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth + 1.0
        ..color = borderColor.withValues(alpha: 0.45),
    );
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..color = trackColor,
    );

    final double dir = backwards ? -1.0 : 1.0;
    final double startAngle = value == null
        ? (-math.pi / 2 + dir * spin.value * math.pi * 2)
        : -math.pi / 2;
    final double sweepAngle = value == null
        ? dir * math.pi * 0.72
        : (value! / 100.0).clamp(0.0, 1.0) * math.pi * 2;
    if (sweepAngle.abs() < 0.01) return;

    final arcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        transform: GradientRotation(startAngle),
        colors: [
          accentColor.withValues(alpha: value == null ? 0.18 : 0.72),
          accentColor,
        ],
      ).createShader(rect);
    canvas.drawArc(rect, startAngle, sweepAngle, false, arcPaint);

    final endAngle = startAngle + sweepAngle;
    final dotCenter = Offset(
      center.dx + math.cos(endAngle) * radius,
      center.dy + math.sin(endAngle) * radius,
    );
    canvas.drawCircle(
      dotCenter,
      strokeWidth * 0.34,
      Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: 0.85),
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.value != value ||
      old.strokeWidth != strokeWidth ||
      old.trackColor != trackColor ||
      old.borderColor != borderColor ||
      old.accentColor != accentColor ||
      old.backwards != backwards;
}
