import 'dart:ui' as ui;
import 'package:flutter/widgets.dart';
import 'shader_palette.dart';
import 'shader_registry.dart';

/// Constant-speed arc-length perimeter sweep border eliminating angular speed
/// distortion on wide banners, tall gacha cards, and chamfered HUD panels.
class PerimeterSweepBorder extends StatefulWidget {
  const PerimeterSweepBorder({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.cornerRadius = 12.0,
    this.borderWidth = 1.8,
    this.chamfered = false,
    this.dualBeam = true,
    this.speed = 0.28,
    this.overlayOnly = false,
    this.enabled = true,
    this.accentOverride,
    this.secondaryAccentOverride,
    this.surfaceColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double cornerRadius;
  final double borderWidth;
  final bool chamfered;
  final bool dualBeam;
  final double speed;
  final bool overlayOnly;
  final bool enabled;
  final Color? accentOverride;
  final Color? secondaryAccentOverride;
  final Color? surfaceColor;

  @override
  State<PerimeterSweepBorder> createState() => _PerimeterSweepBorderState();
}

class _PerimeterSweepBorderState extends State<PerimeterSweepBorder>
    with SingleTickerProviderStateMixin, CachedShaderMixin {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: _durationFor(widget.speed),
  );

  static Duration _durationFor(double speed) {
    final double safeSpeed = speed.abs().clamp(0.02, 4.0);
    return Duration(milliseconds: (1000.0 / safeSpeed).round());
  }

  @override
  void didUpdateWidget(PerimeterSweepBorder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.speed != widget.speed) {
      _clock.duration = _durationFor(widget.speed);
      if (_clock.isAnimating) _clock.repeat();
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  ShapeBorder _fallbackShape(Color color) {
    final BorderSide side = BorderSide(color: color, width: widget.borderWidth);
    if (widget.chamfered) {
      return BeveledRectangleBorder(
        borderRadius: BorderRadius.circular(widget.cornerRadius),
        side: side,
      );
    }
    return RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(widget.cornerRadius),
      side: side,
    );
  }

  @override
  Widget build(BuildContext context) {
    final ShaderKitPalette p = ShaderKitPalette.of(context);
    final ShaderController? ctrl = ShaderScope.maybeOf(context);
    final bool anim = widget.enabled && (ctrl?.animationsEnabled ?? true);
    if (anim && !_clock.isAnimating) _clock.repeat();
    if (!anim && _clock.isAnimating) _clock.stop();

    final ui.FragmentProgram? prog =
        widget.enabled ? ctrl?.program(ShaderId.perimeterSweepBorder) : null;
    final bool shaderActive = prog != null && (ctrl?.enabled ?? false);
    final Color accent = widget.accentOverride ?? p.accent;
    final Color secondary = widget.secondaryAccentOverride ?? p.accentSecondary;

    if (widget.overlayOnly) {
      if (!shaderActive) {
        return DecoratedBox(
          decoration: ShapeDecoration(shape: _fallbackShape(accent.withValues(alpha: 0.55))),
          child: widget.child,
        );
      }
      return Stack(
        fit: StackFit.passthrough,
        children: [
          widget.child,
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _PerimeterSweepPainter(
                    shader: shaderFor(prog),
                    clock: _clock,
                    cornerRadius: widget.cornerRadius,
                    borderWidth: widget.borderWidth,
                    chamfered: widget.chamfered,
                    dualBeam: widget.dualBeam,
                    isDark: p.isDark,
                    accent: accent,
                    secondary: secondary,
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    }

    return DecoratedBox(
      decoration: ShapeDecoration(
        color: widget.surfaceColor ?? p.surfaceCard,
        shape: shaderActive
            ? (widget.chamfered
                ? BeveledRectangleBorder(borderRadius: BorderRadius.circular(widget.cornerRadius))
                : RoundedRectangleBorder(borderRadius: BorderRadius.circular(widget.cornerRadius)))
            : _fallbackShape(widget.enabled ? accent.withValues(alpha: 0.55) : p.borderSubtle),
      ),
      child: Stack(
        children: [
          Padding(padding: widget.padding, child: widget.child),
          if (shaderActive)
            Positioned.fill(
              child: IgnorePointer(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: _PerimeterSweepPainter(
                      shader: shaderFor(prog),
                      clock: _clock,
                      cornerRadius: widget.cornerRadius,
                      borderWidth: widget.borderWidth,
                      chamfered: widget.chamfered,
                      dualBeam: widget.dualBeam,
                      isDark: p.isDark,
                      accent: accent,
                      secondary: secondary,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PerimeterSweepPainter extends CustomPainter {
  _PerimeterSweepPainter({
    required this.shader,
    required this.clock,
    required this.cornerRadius,
    required this.borderWidth,
    required this.chamfered,
    required this.dualBeam,
    required this.isDark,
    required this.accent,
    required this.secondary,
  }) : super(repaint: clock);

  final ui.FragmentShader shader;
  final AnimationController clock;
  final double cornerRadius;
  final double borderWidth;
  final bool chamfered;
  final bool dualBeam;
  final bool isDark;
  final Color accent;
  final Color secondary;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    shader.setFloat(0, size.width);
    shader.setFloat(1, size.height);
    shader.setFloat(2, clock.value);
    shader.setFloat(3, cornerRadius);
    shader.setFloat(4, borderWidth);
    shader.setFloat(5, chamfered ? 1.0 : 0.0);
    shader.setFloat(6, dualBeam ? 1.0 : 0.0);
    shader.setFloat(7, isDark ? 1.0 : 0.0);
    shader.setFloat(8, accent.r);
    shader.setFloat(9, accent.g);
    shader.setFloat(10, accent.b);
    shader.setFloat(11, secondary.r);
    shader.setFloat(12, secondary.g);
    shader.setFloat(13, secondary.b);
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(_PerimeterSweepPainter old) =>
      old.shader != shader ||
      old.cornerRadius != cornerRadius ||
      old.borderWidth != borderWidth ||
      old.chamfered != chamfered ||
      old.dualBeam != dualBeam ||
      old.isDark != isDark ||
      old.accent != accent ||
      old.secondary != secondary;
}
