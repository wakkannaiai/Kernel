import 'dart:ui' as ui;
import 'package:flutter/widgets.dart';
import 'package:flutter_shaders/flutter_shaders.dart' show AnimatedSampler;
import 'shader_palette.dart';
import 'shader_registry.dart';

class LiquidGlassLens extends StatefulWidget {
  const LiquidGlassLens({
    super.key,
    required this.child,
    this.lensRadius = 58.0,
    this.refraction = 0.24,
    this.dispersion = 0.055,
  });

  final Widget child;
  final double lensRadius;
  final double refraction;
  final double dispersion;

  @override
  State<LiquidGlassLens> createState() => _LiquidGlassLensState();
}

class _LiquidGlassLensState extends State<LiquidGlassLens>
    with CachedShaderMixin {
  Offset? _localPointer;

  @override
  Widget build(BuildContext context) {
    final ShaderKitPalette p = ShaderKitPalette.of(context);
    final ShaderController? ctrl = ShaderScope.maybeOf(context);
    final ui.FragmentProgram? prog = ctrl?.program(ShaderId.liquidGlassLens);
    final bool active = prog != null && (ctrl?.enabled ?? false);

    if (!active) return widget.child;
    final ui.FragmentShader shader = shaderFor(prog);

    return MouseRegion(
      onHover: (e) => setState(() => _localPointer = e.localPosition),
      onExit: (_) => setState(() => _localPointer = null),
      child: RepaintBoundary(
        child: AnimatedSampler(
          (ui.Image image, Size size, Canvas canvas) {
            final Offset ptr =
                _localPointer ?? Offset(size.width * 0.56, size.height * 0.48);
            shader.setFloat(0, size.width);
            shader.setFloat(1, size.height);
            shader.setFloat(2, ptr.dx);
            shader.setFloat(3, ptr.dy);
            shader.setFloat(4, widget.lensRadius);
            shader.setFloat(5, widget.refraction);
            shader.setFloat(6, widget.dispersion);
            shader.setFloat(7, p.isDark ? 1.0 : 0.0);
            shader.setImageSampler(0, image);
            canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
          },
          child: widget.child,
        ),
      ),
    );
  }
}

class FrostedAcrylicSurface extends StatefulWidget {
  const FrostedAcrylicSurface({
    super.key,
    required this.child,
    this.blurRadius = 11.0,
    this.frostGrain = 0.032,
    this.radius = 10.0,
    this.tintColor,
  });

  final Widget child;
  final double blurRadius;
  final double frostGrain;
  final double radius;
  final Color? tintColor;

  @override
  State<FrostedAcrylicSurface> createState() => _FrostedAcrylicSurfaceState();
}

class _FrostedAcrylicSurfaceState extends State<FrostedAcrylicSurface>
    with CachedShaderMixin {
  @override
  Widget build(BuildContext context) {
    final ShaderKitPalette p = ShaderKitPalette.of(context);
    final ShaderController? ctrl = ShaderScope.maybeOf(context);
    final ui.FragmentProgram? prog = ctrl?.program(ShaderId.frostedAcrylic);
    final bool active = prog != null && (ctrl?.enabled ?? false);

    if (!active) return widget.child;
    final ui.FragmentShader shader = shaderFor(prog);
    final Color tint = widget.tintColor ?? p.surfaceCard;

    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.radius),
      child: RepaintBoundary(
        child: AnimatedSampler(
          (ui.Image image, Size size, Canvas canvas) {
            shader.setFloat(0, size.width);
            shader.setFloat(1, size.height);
            shader.setFloat(2, widget.blurRadius);
            shader.setFloat(3, widget.frostGrain);
            shader.setFloat(4, p.isDark ? 1.0 : 0.0);
            shader.setFloat(5, widget.radius);
            shader.setFloat(6, tint.r);
            shader.setFloat(7, tint.g);
            shader.setFloat(8, tint.b);
            shader.setImageSampler(0, image);
            canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
          },
          child: widget.child,
        ),
      ),
    );
  }
}

class DissolveTransition extends StatefulWidget {
  const DissolveTransition({
    super.key,
    required this.progress,
    required this.child,
    this.edgeWidth = 0.085,
    this.burnColor,
  });

  final double progress;
  final Widget child;
  final double edgeWidth;
  final Color? burnColor;

  @override
  State<DissolveTransition> createState() => _DissolveTransitionState();
}

class _DissolveTransitionState extends State<DissolveTransition>
    with CachedShaderMixin {
  @override
  Widget build(BuildContext context) {
    final ShaderController? ctrl = ShaderScope.maybeOf(context);
    final ui.FragmentProgram? prog = ctrl?.program(ShaderId.dissolveBurn);
    final bool active = prog != null &&
        (ctrl?.enabled ?? false) &&
        widget.progress > 0.001;

    if (!active) return widget.child;
    final ui.FragmentShader shader = shaderFor(prog);
    final Color burn = widget.burnColor ?? const Color(0xFFFF6B2C);

    return RepaintBoundary(
      child: AnimatedSampler(
        (ui.Image image, Size size, Canvas canvas) {
          shader.setFloat(0, size.width);
          shader.setFloat(1, size.height);
          shader.setFloat(2, widget.progress.clamp(0.0, 1.0));
          shader.setFloat(3, widget.edgeWidth);
          shader.setFloat(4, burn.r);
          shader.setFloat(5, burn.g);
          shader.setFloat(6, burn.b);
          shader.setImageSampler(0, image);
          canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
        },
        child: widget.child,
      ),
    );
  }
}

class ShockwaveRipple extends StatefulWidget {
  const ShockwaveRipple({
    super.key,
    required this.child,
    this.amplitude = 1.0,
    this.previewProgress,
    this.previewCenter,
    this.accentColor,
  });

  final Widget child;
  final double amplitude;
  final double? previewProgress;
  final Offset? previewCenter;
  final Color? accentColor;

  @override
  State<ShockwaveRipple> createState() => _ShockwaveRippleState();
}

class _ShockwaveRippleState extends State<ShockwaveRipple>
    with SingleTickerProviderStateMixin, CachedShaderMixin {
  late final AnimationController _wave = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 850),
  );
  Offset? _tapCenter;

  @override
  void initState() {
    super.initState();
    _wave.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _wave.dispose();
    super.dispose();
  }

  void _trigger(TapDownDetails details) {
    setState(() => _tapCenter = details.localPosition);
    _wave.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    final ShaderController? ctrl = ShaderScope.maybeOf(context);
    final ui.FragmentProgram? prog = ctrl?.program(ShaderId.shockwaveRipple);
    final double progress =
        _wave.isAnimating ? _wave.value : (widget.previewProgress ?? 0.0);
    final bool active = prog != null &&
        (ctrl?.enabled ?? false) &&
        progress > 0.001 &&
        progress < 0.999;

    if (!active) {
      return GestureDetector(
        onTapDown: _trigger,
        child: widget.child,
      );
    }

    final ui.FragmentShader shader = shaderFor(prog);
    final Color accent = widget.accentColor ?? ShaderKitPalette.of(context).accent;
    return GestureDetector(
      onTapDown: _trigger,
      child: RepaintBoundary(
        child: AnimatedSampler(
          (ui.Image image, Size size, Canvas canvas) {
            final Offset center = _tapCenter ??
                widget.previewCenter ??
                Offset(size.width * 0.5, size.height * 0.5);
            shader.setFloat(0, size.width);
            shader.setFloat(1, size.height);
            shader.setFloat(2, center.dx);
            shader.setFloat(3, center.dy);
            shader.setFloat(4, progress);
            shader.setFloat(5, widget.amplitude);
            shader.setFloat(6, accent.r);
            shader.setFloat(7, accent.g);
            shader.setFloat(8, accent.b);
            shader.setImageSampler(0, image);
            canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
          },
          child: widget.child,
        ),
      ),
    );
  }
}

class HologramGlitchWrapper extends StatefulWidget {
  const HologramGlitchWrapper({
    super.key,
    required this.child,
    this.enabled = true,
    this.intensity = 0.85,
    this.accentColor,
  });

  final Widget child;
  final bool enabled;
  final double intensity;
  final Color? accentColor;

  @override
  State<HologramGlitchWrapper> createState() => _HologramGlitchWrapperState();
}

class _HologramGlitchWrapperState extends State<HologramGlitchWrapper>
    with SingleTickerProviderStateMixin, CachedShaderMixin {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 20),
  );

  @override
  void initState() {
    super.initState();
    _clock.addListener(() {
      if (mounted && widget.enabled) setState(() {});
    });
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ShaderKitPalette p = ShaderKitPalette.of(context);
    final ShaderController? ctrl = ShaderScope.maybeOf(context);
    final bool anim = ctrl?.animationsEnabled ?? true;
    final bool shouldTick = anim && widget.enabled && (ctrl?.enabled ?? false);
    if (shouldTick && !_clock.isAnimating) _clock.repeat();
    if (!shouldTick && _clock.isAnimating) _clock.stop();

    final ui.FragmentProgram? prog = ctrl?.program(ShaderId.hologramGlitch);
    final bool active =
        widget.enabled && prog != null && (ctrl?.enabled ?? false);

    if (!active) return widget.child;
    final ui.FragmentShader shader = shaderFor(prog);
    final Color accent = widget.accentColor ?? p.accent;

    return RepaintBoundary(
      child: AnimatedSampler(
        (ui.Image image, Size size, Canvas canvas) {
          shader.setFloat(0, size.width);
          shader.setFloat(1, size.height);
          shader.setFloat(2, _clock.value * 20.0 + 1.35);
          shader.setFloat(3, widget.intensity);
          shader.setFloat(4, p.isDark ? 1.0 : 0.0);
          shader.setFloat(5, accent.r);
          shader.setFloat(6, accent.g);
          shader.setFloat(7, accent.b);
          shader.setImageSampler(0, image);
          canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
        },
        child: widget.child,
      ),
    );
  }
}
