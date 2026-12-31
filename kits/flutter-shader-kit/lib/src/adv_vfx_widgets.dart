import 'dart:ui' as ui;
import 'package:flutter/widgets.dart';
import 'package:flutter_shaders/flutter_shaders.dart' show AnimatedSampler;
import 'shader_registry.dart';

/// Rule-image ADV transition dissolve mask (`ruleKind`: 0 blinds, 1 ripple,
/// 2 brush sweep, 3 spiral, 4 heart bloom, 5 diagonal sparkle).
/// Uses invariant `AnimatedSampler(enabled: active)` so child `State` never resets.
class RuleTransitionMask extends StatefulWidget {
  const RuleTransitionMask({
    super.key,
    required this.progress,
    required this.ruleKind,
    required this.child,
    this.feather = 0.14,
    this.edgeColor = const Color(0xFFFFE4EC),
  });

  final double progress;
  final int ruleKind;
  final double feather;
  final Color edgeColor;
  final Widget child;

  @override
  State<RuleTransitionMask> createState() => _RuleTransitionMaskState();
}

class _RuleTransitionMaskState extends State<RuleTransitionMask>
    with CachedShaderMixin {
  @override
  Widget build(BuildContext context) {
    final ctrl = ShaderScope.maybeOf(context);
    final ui.FragmentProgram? prog = ctrl?.program(ShaderId.ruleTransition);
    final double p = widget.progress.clamp(0.0, 1.0);
    final bool active = prog != null && (ctrl?.enabled ?? false) && p > 0.001;

    return RepaintBoundary(
      child: AnimatedSampler(
        (ui.Image image, Size size, Canvas canvas) {
          if (!active || size.isEmpty) return;
          final ui.FragmentShader shader = shaderFor(prog);
          shader.setFloat(0, size.width);
          shader.setFloat(1, size.height);
          shader.setFloat(2, p);
          shader.setFloat(3, widget.feather.clamp(0.04, 0.35));
          shader.setFloat(4, widget.ruleKind.toDouble());
          shader.setFloat(5, widget.edgeColor.r);
          shader.setFloat(6, widget.edgeColor.g);
          shader.setFloat(7, widget.edgeColor.b);
          shader.setImageSampler(0, image);
          canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
        },
        enabled: active,
        child: widget.child,
      ),
    );
  }
}

/// Transparent atmospheric Komorebi sunlight canopy + drifting bokeh light dust.
/// Ambient clock is gated cleanly on `ShaderScope.animationsEnabled`.
class KomorebiBokehOverlay extends StatefulWidget {
  const KomorebiBokehOverlay({
    super.key,
    this.enabled = true,
    this.intensity = 0.72,
    this.warmth = 0.85,
    this.bokehCount = 8,
    this.tintColor = const Color(0xFFFFE6A8),
  });

  final bool enabled;
  final double intensity;
  final double warmth;
  final int bokehCount;
  final Color tintColor;

  @override
  State<KomorebiBokehOverlay> createState() => _KomorebiBokehOverlayState();
}

class _KomorebiBokehOverlayState extends State<KomorebiBokehOverlay>
    with SingleTickerProviderStateMixin, CachedShaderMixin {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 36),
  );

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = ShaderScope.maybeOf(context);
    final ui.FragmentProgram? prog = ctrl?.program(ShaderId.komorebiBokeh);
    final bool active =
        widget.enabled && prog != null && (ctrl?.enabled ?? false);
    final bool anim = ctrl?.animationsEnabled ?? true;

    if (active && anim && !_clock.isAnimating) _clock.repeat();
    if ((!active || !anim) && _clock.isAnimating) _clock.stop();
    if (!active) return const SizedBox.shrink();

    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _KomorebiPainter(
            shader: shaderFor(prog),
            clock: anim ? _clock : null,
            intensity: widget.intensity,
            warmth: widget.warmth,
            bokehCount: widget.bokehCount.toDouble(),
            tintColor: widget.tintColor,
          ),
        ),
      ),
    );
  }
}

class _KomorebiPainter extends CustomPainter {
  _KomorebiPainter({
    required this.shader,
    required this.clock,
    required this.intensity,
    required this.warmth,
    required this.bokehCount,
    required this.tintColor,
  }) : super(repaint: clock);

  final ui.FragmentShader shader;
  final Animation<double>? clock;
  final double intensity;
  final double warmth;
  final double bokehCount;
  final Color tintColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    shader.setFloat(0, size.width);
    shader.setFloat(1, size.height);
    shader.setFloat(2, (clock?.value ?? 0.14) * 36.0);
    shader.setFloat(3, intensity);
    shader.setFloat(4, warmth);
    shader.setFloat(5, bokehCount);
    shader.setFloat(6, tintColor.r);
    shader.setFloat(7, tintColor.g);
    shader.setFloat(8, tintColor.b);
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(_KomorebiPainter old) =>
      old.shader != shader ||
      old.intensity != intensity ||
      old.warmth != warmth ||
      old.bokehCount != bokehCount ||
      old.tintColor != tintColor;
}
