import 'dart:ui' as ui;
import 'package:flutter/widgets.dart';
import 'frame_shape_borders.dart';
import 'shader_palette.dart';
import 'shader_registry.dart';

/// Analytical corner geometries rendered by [UniversalFrameSdfSurface].
enum UniversalFrameShapeKind {
  round(0.0),
  squircle(1.0),
  bevel(2.0),
  scoop(3.0),
  notch(4.0),
  scallop(5.0);

  const UniversalFrameShapeKind(this.shaderValue);
  final double shaderValue;
}

/// Parameterized 2D SDF frame card supporting 6 corner geometries, optional
/// double hairline inset framing, Linear Gooch rim lighting, and clean CPU
/// [ShapeBorder] fallback when shaders are unloaded or disabled.
class UniversalFrameSdfSurface extends StatefulWidget {
  const UniversalFrameSdfSurface({
    super.key,
    required this.child,
    this.shapeKind = UniversalFrameShapeKind.scoop,
    this.cornerRadius = 14.0,
    this.doubleHairline = true,
    this.strokeWidth = 1.4,
    this.baseColor,
    this.accentColor,
    this.outlineColor,
    this.padding = const EdgeInsets.all(14),
  });

  final Widget child;
  final UniversalFrameShapeKind shapeKind;
  final double cornerRadius;
  final bool doubleHairline;
  final double strokeWidth;
  final Color? baseColor;
  final Color? accentColor;
  final Color? outlineColor;
  final EdgeInsetsGeometry padding;

  @override
  State<UniversalFrameSdfSurface> createState() =>
      _UniversalFrameSdfSurfaceState();
}

class _UniversalFrameSdfSurfaceState extends State<UniversalFrameSdfSurface>
    with CachedShaderMixin {
  final ValueNotifier<Offset?> _ptr = ValueNotifier<Offset?>(null);

  @override
  void dispose() {
    _ptr.dispose();
    super.dispose();
  }

  ShapeBorder _fallbackBorder(Color outline) {
    final BorderSide side = BorderSide(color: outline, width: widget.strokeWidth);
    switch (widget.shapeKind) {
      case UniversalFrameShapeKind.scoop:
        return ScoopRectangleBorder(radius: widget.cornerRadius, side: side);
      case UniversalFrameShapeKind.notch:
        return NotchRectangleBorder(notchSize: widget.cornerRadius, side: side);
      case UniversalFrameShapeKind.bevel:
        return BeveledRectangleBorder(
          borderRadius: BorderRadius.circular(widget.cornerRadius),
          side: side,
        );
      case UniversalFrameShapeKind.squircle:
        return ContinuousRectangleBorder(
          borderRadius: BorderRadius.circular(widget.cornerRadius * 1.6),
          side: side,
        );
      case UniversalFrameShapeKind.round:
      case UniversalFrameShapeKind.scallop:
        return RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(widget.cornerRadius),
          side: side,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final ShaderKitPalette p = ShaderKitPalette.of(context);
    final Color base = widget.baseColor ?? p.surfaceCard;
    final Color accent = widget.accentColor ?? p.accent;
    final Color outline = widget.outlineColor ?? p.outline;

    final ShaderController? ctrl = ShaderScope.maybeOf(context);
    final ui.FragmentProgram? prog = ctrl?.program(ShaderId.universalFrameSdf);
    if (prog == null || !(ctrl?.enabled ?? false)) {
      return DecoratedBox(
        decoration: ShapeDecoration(
          color: base,
          shape: _fallbackBorder(outline),
        ),
        child: Padding(padding: widget.padding, child: widget.child),
      );
    }

    return MouseRegion(
      onHover: (e) => _ptr.value = e.localPosition,
      onExit: (_) => _ptr.value = null,
      child: CustomPaint(
        painter: _UniversalFrameSdfPainter(
          shader: shaderFor(prog),
          pointer: _ptr,
          baseColor: base,
          accentColor: accent,
          outlineColor: outline,
          shapeKind: widget.shapeKind,
          cornerRadius: widget.cornerRadius,
          doubleHairline: widget.doubleHairline,
          strokeWidth: widget.strokeWidth,
        ),
        child: Padding(padding: widget.padding, child: widget.child),
      ),
    );
  }
}

class _UniversalFrameSdfPainter extends CustomPainter {
  _UniversalFrameSdfPainter({
    required this.shader,
    required this.pointer,
    required this.baseColor,
    required this.accentColor,
    required this.outlineColor,
    required this.shapeKind,
    required this.cornerRadius,
    required this.doubleHairline,
    required this.strokeWidth,
  }) : super(repaint: pointer);

  final ui.FragmentShader shader;
  final ValueNotifier<Offset?> pointer;
  final Color baseColor;
  final Color accentColor;
  final Color outlineColor;
  final UniversalFrameShapeKind shapeKind;
  final double cornerRadius;
  final bool doubleHairline;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final Offset ptr =
        pointer.value ?? Offset(size.width * 0.28, size.height * 0.24);
    shader.setFloat(0, size.width);
    shader.setFloat(1, size.height);
    shader.setFloat(2, ptr.dx);
    shader.setFloat(3, ptr.dy);
    shader.setFloat(4, baseColor.r);
    shader.setFloat(5, baseColor.g);
    shader.setFloat(6, baseColor.b);
    shader.setFloat(7, accentColor.r);
    shader.setFloat(8, accentColor.g);
    shader.setFloat(9, accentColor.b);
    shader.setFloat(10, outlineColor.r);
    shader.setFloat(11, outlineColor.g);
    shader.setFloat(12, outlineColor.b);
    shader.setFloat(13, shapeKind.shaderValue);
    shader.setFloat(14, cornerRadius);
    shader.setFloat(15, doubleHairline ? 1.0 : 0.0);
    shader.setFloat(16, strokeWidth);
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(_UniversalFrameSdfPainter old) {
    return old.shader != shader ||
        old.baseColor != baseColor ||
        old.accentColor != accentColor ||
        old.outlineColor != outlineColor ||
        old.shapeKind != shapeKind ||
        old.cornerRadius != cornerRadius ||
        old.doubleHairline != doubleHairline ||
        old.strokeWidth != strokeWidth;
  }
}
