import 'dart:ui' as ui;
import 'package:flutter/widgets.dart';
import 'shader_registry.dart';

/// GLSL multi-layer HP/MP/Shield/Energy bar with lagging damage ghost trail,
/// animated meniscus wave edge, and fixed-pixel non-stretching segment ticks.
class GameResourceBarShader extends StatefulWidget {
  const GameResourceBarShader({
    super.key,
    required this.value,
    this.trailValue,
    this.shieldValue = 0.0,
    this.segments = 0,
    this.waveAmp = 0.65,
    this.skew = 0.0,
    this.fillColor = const Color(0xFF10B981),
    this.trailColor = const Color(0xFFFBBF24),
    this.lowPulse = 0.0,
    this.height = 18.0,
    this.child,
  });

  final double value;
  final double? trailValue;
  final double shieldValue;
  final int segments;
  final double waveAmp;
  final double skew;
  final Color fillColor;
  final Color trailColor;
  final double lowPulse;
  final double height;
  final Widget? child;

  @override
  State<GameResourceBarShader> createState() => _GameResourceBarShaderState();
}

class _GameResourceBarShaderState extends State<GameResourceBarShader>
    with SingleTickerProviderStateMixin, CachedShaderMixin {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 24),
  );

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = ShaderScope.maybeOf(context);
    final bool anim = ctrl?.animationsEnabled ?? true;
    final ui.FragmentProgram? prog = ctrl?.program(ShaderId.gameResourceBar);
    final bool active = prog != null && (ctrl?.enabled ?? false);
    final double v = widget.value.clamp(0.0, 1.0);
    final double trail = (widget.trailValue ?? v).clamp(v, 1.0);

    if (active && anim && !_clock.isAnimating) _clock.repeat();
    if ((!active || !anim) && _clock.isAnimating) _clock.stop();

    if (!active) {
      return SizedBox(
        height: widget.height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0xFF141821),
                border: Border.all(color: const Color(0xFF334155)),
              ),
            ),
            FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: trail,
              child: ColoredBox(color: widget.trailColor.withValues(alpha: 0.72)),
            ),
            FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: v,
              child: ColoredBox(color: widget.fillColor),
            ),
            ?widget.child,
          ],
        ),
      );
    }

    return SizedBox(
      height: widget.height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: CustomPaint(
              painter: _ResourceBarPainter(
                shader: shaderFor(prog),
                clock: anim ? _clock : null,
                value: v,
                trailValue: trail,
                shieldValue: widget.shieldValue.clamp(0.0, 1.0),
                segments: widget.segments.toDouble(),
                waveAmp: widget.waveAmp,
                skew: widget.skew,
                fillColor: widget.fillColor,
                trailColor: widget.trailColor,
                lowPulse: widget.lowPulse.clamp(0.0, 1.0),
              ),
            ),
          ),
          ?widget.child,
        ],
      ),
    );
  }
}

class _ResourceBarPainter extends CustomPainter {
  _ResourceBarPainter({
    required this.shader,
    required this.clock,
    required this.value,
    required this.trailValue,
    required this.shieldValue,
    required this.segments,
    required this.waveAmp,
    required this.skew,
    required this.fillColor,
    required this.trailColor,
    required this.lowPulse,
  }) : super(repaint: clock);

  final ui.FragmentShader shader;
  final Animation<double>? clock;
  final double value;
  final double trailValue;
  final double shieldValue;
  final double segments;
  final double waveAmp;
  final double skew;
  final Color fillColor;
  final Color trailColor;
  final double lowPulse;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final double seconds = (clock?.value ?? 0.12) * 24.0;
    shader.setFloat(0, size.width);
    shader.setFloat(1, size.height);
    shader.setFloat(2, value);
    shader.setFloat(3, trailValue);
    shader.setFloat(4, shieldValue);
    shader.setFloat(5, segments);
    shader.setFloat(6, waveAmp);
    shader.setFloat(7, skew);
    shader.setFloat(8, seconds);
    shader.setFloat(9, fillColor.r);
    shader.setFloat(10, fillColor.g);
    shader.setFloat(11, fillColor.b);
    shader.setFloat(12, trailColor.r);
    shader.setFloat(13, trailColor.g);
    shader.setFloat(14, trailColor.b);
    shader.setFloat(15, lowPulse);
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(_ResourceBarPainter old) {
    return old.shader != shader ||
        old.value != value ||
        old.trailValue != trailValue ||
        old.shieldValue != shieldValue ||
        old.segments != segments ||
        old.waveAmp != waveAmp ||
        old.skew != skew ||
        old.fillColor != fillColor ||
        old.trailColor != trailColor ||
        old.lowPulse != lowPulse;
  }
}

/// Pure GLSL polar 12-o'clock clockwise radial cooldown sweep overlay.
/// `shapeMode`: 0 rounded rect, 1 circle, 2 chamfered octagon.
class RadialCooldownShader extends StatefulWidget {
  const RadialCooldownShader({
    super.key,
    required this.progress,
    this.readyFlash = 0.0,
    this.shapeMode = 0,
    this.accentColor = const Color(0xFF60CDFF),
    this.time = 0.0,
  });

  final double progress;
  final double readyFlash;
  final int shapeMode;
  final Color accentColor;
  final double time;

  @override
  State<RadialCooldownShader> createState() => _RadialCooldownShaderState();
}

class _RadialCooldownShaderState extends State<RadialCooldownShader>
    with CachedShaderMixin {
  @override
  Widget build(BuildContext context) {
    final ctrl = ShaderScope.maybeOf(context);
    final ui.FragmentProgram? prog = ctrl?.program(ShaderId.radialCooldownSweep);
    final double cd = widget.progress.clamp(0.0, 1.0);
    final double flash = widget.readyFlash.clamp(0.0, 1.0);
    if (prog == null || !(ctrl?.enabled ?? false)) {
      if (cd <= 0.001) return const SizedBox.shrink();
      return DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0xAA080C14),
          borderRadius: BorderRadius.circular(widget.shapeMode == 1 ? 999 : 8),
        ),
      );
    }

    return CustomPaint(
      painter: _RadialCooldownPainter(
        shader: shaderFor(prog),
        progress: cd,
        readyFlash: flash,
        shapeMode: widget.shapeMode.toDouble(),
        accentColor: widget.accentColor,
        time: widget.time,
      ),
    );
  }
}

class _RadialCooldownPainter extends CustomPainter {
  const _RadialCooldownPainter({
    required this.shader,
    required this.progress,
    required this.readyFlash,
    required this.shapeMode,
    required this.accentColor,
    required this.time,
  });

  final ui.FragmentShader shader;
  final double progress;
  final double readyFlash;
  final double shapeMode;
  final Color accentColor;
  final double time;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    shader.setFloat(0, size.width);
    shader.setFloat(1, size.height);
    shader.setFloat(2, progress);
    shader.setFloat(3, time);
    shader.setFloat(4, readyFlash);
    shader.setFloat(5, shapeMode);
    shader.setFloat(6, accentColor.r);
    shader.setFloat(7, accentColor.g);
    shader.setFloat(8, accentColor.b);
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(_RadialCooldownPainter old) {
    return old.shader != shader ||
        old.progress != progress ||
        old.readyFlash != readyFlash ||
        old.shapeMode != shapeMode ||
        old.accentColor != accentColor ||
        old.time != time;
  }
}
