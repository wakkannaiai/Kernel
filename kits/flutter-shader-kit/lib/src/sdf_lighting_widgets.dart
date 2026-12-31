import 'dart:ui' as ui;
import 'package:flutter/widgets.dart';
import 'shader_palette.dart';
import 'shader_registry.dart';

class SdfSoftShadowStage extends StatefulWidget {
  const SdfSoftShadowStage({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.radius = 8.0,
    this.lightRadius = 210.0,
    this.baseColor,
    this.borderColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final double lightRadius;
  final Color? baseColor;
  final Color? borderColor;

  @override
  State<SdfSoftShadowStage> createState() => _SdfSoftShadowStageState();
}

class _SdfSoftShadowStageState extends State<SdfSoftShadowStage>
    with CachedShaderMixin {
  final ValueNotifier<Offset?> _light = ValueNotifier<Offset?>(null);

  @override
  void dispose() {
    _light.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ShaderKitPalette p = ShaderKitPalette.of(context);
    final ShaderController? ctrl = ShaderScope.maybeOf(context);
    final ui.FragmentProgram? prog = ctrl?.program(ShaderId.sdfSoftShadow);

    if (prog == null || !(ctrl?.enabled ?? false)) {
      return Container(
        padding: widget.padding,
        decoration: shaderKitCardDecoration(p, radius: widget.radius),
        child: widget.child,
      );
    }

    return MouseRegion(
      onHover: (e) => _light.value = e.localPosition,
      onExit: (_) => _light.value = null,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(widget.radius),
        child: Stack(
          children: [
            Positioned.fill(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _SoftShadowPainter(
                    shader: shaderFor(prog),
                    light: _light,
                    lightRadius: widget.lightRadius,
                    isDark: p.isDark,
                    radius: widget.radius,
                    accent: p.accent,
                    baseColor: widget.baseColor ?? p.surfaceCard,
                    borderColor: widget.borderColor ?? p.borderSubtle,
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

class _SoftShadowPainter extends CustomPainter {
  _SoftShadowPainter({
    required this.shader,
    required this.light,
    required this.lightRadius,
    required this.isDark,
    required this.radius,
    required this.accent,
    required this.baseColor,
    required this.borderColor,
  }) : super(repaint: light);

  final ui.FragmentShader shader;
  final ValueNotifier<Offset?> light;
  final double lightRadius;
  final bool isDark;
  final double radius;
  final Color accent;
  final Color baseColor;
  final Color borderColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final Offset lp = light.value ?? Offset(size.width * 0.16, size.height * 0.24);
    shader.setFloat(0, size.width);
    shader.setFloat(1, size.height);
    shader.setFloat(2, lp.dx);
    shader.setFloat(3, lp.dy);
    shader.setFloat(4, lightRadius);
    shader.setFloat(5, isDark ? 1.0 : 0.0);
    shader.setFloat(6, radius);
    shader.setFloat(7, accent.r);
    shader.setFloat(8, accent.g);
    shader.setFloat(9, accent.b);
    shader.setFloat(10, baseColor.r);
    shader.setFloat(11, baseColor.g);
    shader.setFloat(12, baseColor.b);
    shader.setFloat(13, borderColor.r);
    shader.setFloat(14, borderColor.g);
    shader.setFloat(15, borderColor.b);
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(_SoftShadowPainter oldDelegate) =>
      oldDelegate.shader != shader ||
      oldDelegate.isDark != isDark ||
      oldDelegate.lightRadius != lightRadius ||
      oldDelegate.accent != accent ||
      oldDelegate.baseColor != baseColor ||
      oldDelegate.borderColor != borderColor;
}

class SdfAmbientOcclusionSurface extends StatefulWidget {
  const SdfAmbientOcclusionSurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.radius = 8.0,
    this.aoEnabled = true,
    this.baseColor,
    this.borderColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final bool aoEnabled;
  final Color? baseColor;
  final Color? borderColor;

  @override
  State<SdfAmbientOcclusionSurface> createState() =>
      _SdfAmbientOcclusionSurfaceState();
}

class _SdfAmbientOcclusionSurfaceState extends State<SdfAmbientOcclusionSurface>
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
    final ui.FragmentProgram? prog = ctrl?.program(ShaderId.sdfAmbientOcclusion);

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
                  painter: _AoPainter(
                    shader: shaderFor(prog),
                    pointer: _ptr,
                    aoEnabled: widget.aoEnabled,
                    isDark: p.isDark,
                    radius: widget.radius,
                    accent: p.accent,
                    baseColor: widget.baseColor ?? p.surfaceCard,
                    borderColor: widget.borderColor ?? p.borderSubtle,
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

class _AoPainter extends CustomPainter {
  _AoPainter({
    required this.shader,
    required this.pointer,
    required this.aoEnabled,
    required this.isDark,
    required this.radius,
    required this.accent,
    required this.baseColor,
    required this.borderColor,
  }) : super(repaint: pointer);

  final ui.FragmentShader shader;
  final ValueNotifier<Offset?> pointer;
  final bool aoEnabled;
  final bool isDark;
  final double radius;
  final Color accent;
  final Color baseColor;
  final Color borderColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final Offset lp = pointer.value ?? Offset(size.width * 0.5, size.height * 0.45);
    shader.setFloat(0, size.width);
    shader.setFloat(1, size.height);
    shader.setFloat(2, lp.dx);
    shader.setFloat(3, lp.dy);
    shader.setFloat(4, aoEnabled ? 1.0 : 0.0);
    shader.setFloat(5, isDark ? 1.0 : 0.0);
    shader.setFloat(6, radius);
    shader.setFloat(7, accent.r);
    shader.setFloat(8, accent.g);
    shader.setFloat(9, accent.b);
    shader.setFloat(10, baseColor.r);
    shader.setFloat(11, baseColor.g);
    shader.setFloat(12, baseColor.b);
    shader.setFloat(13, borderColor.r);
    shader.setFloat(14, borderColor.g);
    shader.setFloat(15, borderColor.b);
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(_AoPainter oldDelegate) =>
      oldDelegate.shader != shader ||
      oldDelegate.aoEnabled != aoEnabled ||
      oldDelegate.isDark != isDark ||
      oldDelegate.accent != accent ||
      oldDelegate.baseColor != baseColor ||
      oldDelegate.borderColor != borderColor;
}
