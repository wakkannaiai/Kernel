import 'dart:ui' as ui;
import 'package:flutter/widgets.dart';
import 'package:flutter_shaders/flutter_shaders.dart' show AnimatedSampler;
import 'shader_registry.dart';

/// Optional curved CRT glass overlay with phosphor subpixel tint and scanlines.
/// Bypasses `AnimatedSampler` completely when disabled or shader unavailable.
class CrtBarrelOverlay extends StatefulWidget {
  const CrtBarrelOverlay({
    super.key,
    required this.enabled,
    required this.child,
    this.curvature = 0.16,
    this.scanlineStrength = 0.28,
    this.chromatic = 0.30,
  });

  final bool enabled;
  final Widget child;
  final double curvature;
  final double scanlineStrength;
  final double chromatic;

  @override
  State<CrtBarrelOverlay> createState() => _CrtBarrelOverlayState();
}

class _CrtBarrelOverlayState extends State<CrtBarrelOverlay>
    with SingleTickerProviderStateMixin, CachedShaderMixin {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 20),
  );

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = ShaderScope.maybeOf(context);
    final ui.FragmentProgram? prog = ctrl?.program(ShaderId.crtBarrelScreen);
    final bool active = widget.enabled && prog != null && (ctrl?.enabled ?? false);
    final bool anim = ctrl?.animationsEnabled ?? true;

    if (active && anim && !_clock.isAnimating) _clock.repeat();
    if ((!active || !anim) && _clock.isAnimating) _clock.stop();

    return AnimatedBuilder(
      animation: _clock,
      builder: (_, child) => RepaintBoundary(
        child: AnimatedSampler(
          (ui.Image image, Size size, Canvas canvas) {
            if (!active || size.isEmpty) return;
            final ui.FragmentShader shader = shaderFor(prog);
            shader.setFloat(0, size.width);
            shader.setFloat(1, size.height);
            shader.setFloat(2, _clock.value * 20.0);
            shader.setFloat(3, widget.curvature);
            shader.setFloat(4, widget.scanlineStrength);
            shader.setFloat(5, widget.chromatic);
            shader.setImageSampler(0, image);
            canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
          },
          enabled: active,
          child: child!,
        ),
      ),
      child: widget.child,
    );
  }
}

/// Radial RGB chromatic aberration + breathing damage vignette overlay.
/// Zero-cost pass-through when both `impact` and `lowHealth` are idle (`<= 0.001`).
class ImpactChromaticOverlay extends StatefulWidget {
  const ImpactChromaticOverlay({
    super.key,
    required this.impact,
    required this.child,
    this.lowHealth = 0.0,
    this.tintColor = const Color(0xFFE11D48),
    this.time = 0.0,
  });

  final double impact;
  final double lowHealth;
  final Color tintColor;
  final double time;
  final Widget child;

  @override
  State<ImpactChromaticOverlay> createState() => _ImpactChromaticOverlayState();
}

class _ImpactChromaticOverlayState extends State<ImpactChromaticOverlay>
    with CachedShaderMixin {
  @override
  Widget build(BuildContext context) {
    final ctrl = ShaderScope.maybeOf(context);
    final ui.FragmentProgram? prog = ctrl?.program(ShaderId.impactChromaticVignette);
    final double imp = widget.impact.clamp(0.0, 1.0);
    final double low = widget.lowHealth.clamp(0.0, 1.0);
    final bool active =
        prog != null && (ctrl?.enabled ?? false) && (imp > 0.001 || low > 0.001);

    return RepaintBoundary(
      child: AnimatedSampler(
        (ui.Image image, Size size, Canvas canvas) {
          if (!active || size.isEmpty) return;
          final ui.FragmentShader shader = shaderFor(prog);
          shader.setFloat(0, size.width);
          shader.setFloat(1, size.height);
          shader.setFloat(2, imp);
          shader.setFloat(3, low);
          shader.setFloat(4, widget.time);
          shader.setFloat(5, widget.tintColor.r);
          shader.setFloat(6, widget.tintColor.g);
          shader.setFloat(7, widget.tintColor.b);
          shader.setImageSampler(0, image);
          canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
        },
        enabled: active,
        child: widget.child,
      ),
    );
  }
}

/// Multi-phase gacha summoning light pillar, nova ring burst, and volumetric god rays.
/// `rarity`: 0 = R (cyan-blue), 1 = SR (violet-magenta), 2 = SSR (gold-prismatic).
class GachaRarityBeamStage extends StatefulWidget {
  const GachaRarityBeamStage({
    super.key,
    required this.progress,
    required this.rarity,
    required this.primaryColor,
    this.time = 0.0,
    this.focus = const Offset(0.5, 0.48),
    this.child,
  });

  final double progress;
  final int rarity;
  final Color primaryColor;
  final double time;
  final Offset focus;
  final Widget? child;

  @override
  State<GachaRarityBeamStage> createState() => _GachaRarityBeamStageState();
}

class _GachaRarityBeamStageState extends State<GachaRarityBeamStage>
    with CachedShaderMixin {
  @override
  Widget build(BuildContext context) {
    final ctrl = ShaderScope.maybeOf(context);
    final ui.FragmentProgram? prog = ctrl?.program(ShaderId.gachaRarityBeam);
    if (prog == null || !(ctrl?.enabled ?? false)) {
      return DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(widget.focus.dx * 2 - 1, widget.focus.dy * 2 - 1),
            radius: 0.9,
            colors: [widget.primaryColor.withValues(alpha: 0.48), const Color(0xFF0A0D16)],
          ),
        ),
        child: widget.child,
      );
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: CustomPaint(
            painter: _GachaBeamPainter(
              shader: shaderFor(prog),
              progress: widget.progress.clamp(0.0, 1.0),
              rarity: widget.rarity.toDouble(),
              primaryColor: widget.primaryColor,
              time: widget.time,
              focus: widget.focus,
            ),
          ),
        ),
        ?widget.child,
      ],
    );
  }
}

class _GachaBeamPainter extends CustomPainter {
  const _GachaBeamPainter({
    required this.shader,
    required this.progress,
    required this.rarity,
    required this.primaryColor,
    required this.time,
    required this.focus,
  });

  final ui.FragmentShader shader;
  final double progress;
  final double rarity;
  final Color primaryColor;
  final double time;
  final Offset focus;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    shader.setFloat(0, size.width);
    shader.setFloat(1, size.height);
    shader.setFloat(2, time);
    shader.setFloat(3, progress);
    shader.setFloat(4, rarity);
    shader.setFloat(5, focus.dx);
    shader.setFloat(6, focus.dy);
    shader.setFloat(7, primaryColor.r);
    shader.setFloat(8, primaryColor.g);
    shader.setFloat(9, primaryColor.b);
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(_GachaBeamPainter old) {
    return old.shader != shader ||
        old.progress != progress ||
        old.rarity != rarity ||
        old.primaryColor != primaryColor ||
        old.time != time ||
        old.focus != focus;
  }
}
