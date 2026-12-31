import 'dart:ui' as ui;
import 'package:flutter/widgets.dart';
import 'shader_palette.dart';
import 'shader_registry.dart';

class VoronoiCrystalSurface extends StatefulWidget {
  const VoronoiCrystalSurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 8.0,
    this.scale = 4.6,
    this.baseColor,
    this.accentColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final double scale;
  final Color? baseColor;
  final Color? accentColor;

  @override
  State<VoronoiCrystalSurface> createState() => _VoronoiCrystalSurfaceState();
}

class _VoronoiCrystalSurfaceState extends State<VoronoiCrystalSurface>
    with SingleTickerProviderStateMixin, CachedShaderMixin {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 30),
  );
  final ValueNotifier<Offset?> _ptr = ValueNotifier<Offset?>(null);

  @override
  void dispose() {
    _clock.dispose();
    _ptr.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ShaderKitPalette p = ShaderKitPalette.of(context);
    final ShaderController? ctrl = ShaderScope.maybeOf(context);
    final bool anim = ctrl?.animationsEnabled ?? true;
    if (anim && !_clock.isAnimating) _clock.repeat();
    if (!anim && _clock.isAnimating) _clock.stop();

    final ui.FragmentProgram? prog = ctrl?.program(ShaderId.voronoiCrystal);
    if (prog == null || !(ctrl?.enabled ?? false)) {
      return Container(
        padding: widget.padding,
        decoration: shaderKitCardDecoration(p, radius: widget.radius),
        child: widget.child,
      );
    }

    return MouseRegion(
      onHover: (e) => _ptr.value = e.localPosition,
      onExit: (_) => _ptr.value = null,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(widget.radius),
        child: Stack(
          children: [
            Positioned.fill(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _VoronoiPainter(
                    shader: shaderFor(prog),
                    clock: _clock,
                    pointer: _ptr,
                    scale: widget.scale,
                    isDark: p.isDark,
                    radius: widget.radius,
                    baseColor: widget.baseColor ?? p.surfaceCard,
                    accentColor: widget.accentColor ?? p.accent,
                  ),
                ),
              ),
            ),
            Padding(padding: widget.padding, child: widget.child),
          ],
        ),
      ),
    );
  }
}

class _VoronoiPainter extends CustomPainter {
  _VoronoiPainter({
    required this.shader,
    required this.clock,
    required this.pointer,
    required this.scale,
    required this.isDark,
    required this.radius,
    required this.baseColor,
    required this.accentColor,
  }) : super(repaint: Listenable.merge([clock, pointer]));

  final ui.FragmentShader shader;
  final AnimationController clock;
  final ValueNotifier<Offset?> pointer;
  final double scale;
  final bool isDark;
  final double radius;
  final Color baseColor;
  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final Offset ptr = pointer.value ?? Offset(size.width * 0.72, size.height * 0.36);
    shader.setFloat(0, size.width);
    shader.setFloat(1, size.height);
    shader.setFloat(2, clock.value * 30.0);
    shader.setFloat(3, ptr.dx);
    shader.setFloat(4, ptr.dy);
    shader.setFloat(5, scale);
    shader.setFloat(6, isDark ? 1.0 : 0.0);
    shader.setFloat(7, radius);
    shader.setFloat(8, baseColor.r);
    shader.setFloat(9, baseColor.g);
    shader.setFloat(10, baseColor.b);
    shader.setFloat(11, accentColor.r);
    shader.setFloat(12, accentColor.g);
    shader.setFloat(13, accentColor.b);
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(_VoronoiPainter oldDelegate) =>
      oldDelegate.shader != shader ||
      oldDelegate.isDark != isDark ||
      oldDelegate.scale != scale ||
      oldDelegate.baseColor != baseColor ||
      oldDelegate.accentColor != accentColor;
}

class AnisotropicBrushedMetal extends StatefulWidget {
  const AnisotropicBrushedMetal({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 8.0,
    this.brushAngle = 0.0,
    this.baseColor,
    this.accentColor,
    this.outlineColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final double brushAngle;
  final Color? baseColor;
  final Color? accentColor;
  final Color? outlineColor;

  @override
  State<AnisotropicBrushedMetal> createState() =>
      _AnisotropicBrushedMetalState();
}

class _AnisotropicBrushedMetalState extends State<AnisotropicBrushedMetal>
    with CachedShaderMixin {
  final ValueNotifier<Offset?> _ptr = ValueNotifier<Offset?>(null);

  @override
  void dispose() {
    _ptr.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ShaderKitPalette p = ShaderKitPalette.of(context);
    final ShaderController? ctrl = ShaderScope.maybeOf(context);
    final ui.FragmentProgram? prog = ctrl?.program(ShaderId.anisotropicMetal);
    if (prog == null || !(ctrl?.enabled ?? false)) {
      return Container(
        padding: widget.padding,
        decoration: shaderKitCardDecoration(p, radius: widget.radius),
        child: widget.child,
      );
    }

    return MouseRegion(
      onHover: (e) => _ptr.value = e.localPosition,
      onExit: (_) => _ptr.value = null,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(widget.radius),
        child: Stack(
          children: [
            Positioned.fill(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _AnisotropicPainter(
                    shader: shaderFor(prog),
                    pointer: _ptr,
                    brushAngle: widget.brushAngle,
                    isDark: p.isDark,
                    radius: widget.radius,
                    baseColor: widget.baseColor ?? p.surfaceCard,
                    accentColor: widget.accentColor ?? p.accent,
                    outlineColor: widget.outlineColor ?? p.outline,
                  ),
                ),
              ),
            ),
            Padding(padding: widget.padding, child: widget.child),
          ],
        ),
      ),
    );
  }
}

class _AnisotropicPainter extends CustomPainter {
  _AnisotropicPainter({
    required this.shader,
    required this.pointer,
    required this.brushAngle,
    required this.isDark,
    required this.radius,
    required this.baseColor,
    required this.accentColor,
    required this.outlineColor,
  }) : super(repaint: pointer);

  final ui.FragmentShader shader;
  final ValueNotifier<Offset?> pointer;
  final double brushAngle;
  final bool isDark;
  final double radius;
  final Color baseColor;
  final Color accentColor;
  final Color outlineColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final Offset ptr = pointer.value ?? Offset(size.width * 0.62, size.height * 0.28);
    shader.setFloat(0, size.width);
    shader.setFloat(1, size.height);
    shader.setFloat(2, ptr.dx);
    shader.setFloat(3, ptr.dy);
    shader.setFloat(4, brushAngle);
    shader.setFloat(5, isDark ? 1.0 : 0.0);
    shader.setFloat(6, radius);
    shader.setFloat(7, baseColor.r);
    shader.setFloat(8, baseColor.g);
    shader.setFloat(9, baseColor.b);
    shader.setFloat(10, accentColor.r);
    shader.setFloat(11, accentColor.g);
    shader.setFloat(12, accentColor.b);
    shader.setFloat(13, outlineColor.r);
    shader.setFloat(14, outlineColor.g);
    shader.setFloat(15, outlineColor.b);
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(_AnisotropicPainter oldDelegate) =>
      oldDelegate.shader != shader ||
      oldDelegate.isDark != isDark ||
      oldDelegate.brushAngle != brushAngle ||
      oldDelegate.baseColor != baseColor ||
      oldDelegate.accentColor != accentColor ||
      oldDelegate.outlineColor != outlineColor;
}
