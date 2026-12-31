import 'dart:ui' as ui;
import 'package:flutter/widgets.dart';
import 'shader_palette.dart';
import 'shader_registry.dart';

/// Generic 2D SDF recessed-cavity surface with overhead AO shadow,
/// bottom catch-light bevel, micro-grain, and global pointer rim glimmer.
class RecessedWellSurface extends StatefulWidget {
  const RecessedWellSurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(12),
    this.radius = 8.0,
    this.baseColor,
    this.borderColor,
    this.accentOverride,
    this.depth = 1.0,
    this.forceShaderEnabled,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? baseColor;
  final Color? borderColor;
  final Color? accentOverride;
  final double depth;
  final bool? forceShaderEnabled;

  @override
  State<RecessedWellSurface> createState() => _RecessedWellSurfaceState();
}

class _RecessedWellSurfaceState extends State<RecessedWellSurface>
    with CachedShaderMixin {
  final GlobalKey _boxKey = GlobalKey();

  Color _defaultBase(ShaderKitPalette p) {
    return p.isDark
        ? Color.lerp(p.surfaceCard, const Color(0xFF000000), 0.28)!
        : Color.lerp(p.surfaceCard, p.micaCanvas, 0.65)!;
  }

  @override
  Widget build(BuildContext context) {
    final ShaderKitPalette p = ShaderKitPalette.of(context);
    final ShaderController? ctrl = ShaderScope.maybeOf(context);
    final ui.FragmentProgram? program = ctrl?.program(ShaderId.recessedWell);
    final bool shaderActive =
        (widget.forceShaderEnabled ?? (ctrl?.enabled ?? false)) &&
            program != null;
    final Color rawBase = widget.baseColor ?? _defaultBase(p);
    final Color base = rawBase.a < 0.99
        ? Color.alphaBlend(rawBase, p.surfaceCard)
        : rawBase;
    final Color border = widget.borderColor ?? p.borderSubtle;

    if (!shaderActive || ctrl == null) {
      return Container(
        key: _boxKey,
        padding: widget.padding,
        decoration: BoxDecoration(
          color: base,
          borderRadius: BorderRadius.circular(widget.radius),
          border: Border.all(color: border),
        ),
        child: widget.child,
      );
    }

    return Container(
      key: _boxKey,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(widget.radius),
        border: Border.all(color: border.withValues(alpha: p.isDark ? 0.55 : 0.7)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _RecessedWellPainter(
                    shader: shaderFor(program),
                    controller: ctrl,
                    boxKey: _boxKey,
                    cornerRadius: widget.radius,
                    isDark: p.isDark,
                    baseColor: base,
                    accent: widget.accentOverride ?? p.accent,
                    depth: widget.depth,
                  ),
                ),
              ),
            ),
          ),
          Padding(padding: widget.padding, child: widget.child),
        ],
      ),
    );
  }
}

class _RecessedWellPainter extends CustomPainter {
  _RecessedWellPainter({
    required this.shader,
    required this.controller,
    required this.boxKey,
    required this.cornerRadius,
    required this.isDark,
    required this.baseColor,
    required this.accent,
    required this.depth,
  }) : super(repaint: Listenable.merge([controller.globalPointer, controller]));

  final ui.FragmentShader shader;
  final ShaderController controller;
  final GlobalKey boxKey;
  final double cornerRadius;
  final bool isDark;
  final Color baseColor;
  final Color accent;
  final double depth;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    Offset localPtr = const Offset(-9999, -9999);
    final Offset? globalPos = controller.globalPointer.value;
    if (globalPos != null) {
      final RenderObject? ro = boxKey.currentContext?.findRenderObject();
      if (ro is RenderBox && ro.hasSize && ro.attached) {
        localPtr = ro.globalToLocal(globalPos);
      }
    }

    shader.setFloat(0, size.width);
    shader.setFloat(1, size.height);
    shader.setFloat(2, localPtr.dx);
    shader.setFloat(3, localPtr.dy);
    shader.setFloat(4, isDark ? 1.0 : 0.0);
    shader.setFloat(5, cornerRadius);
    shader.setFloat(6, baseColor.r);
    shader.setFloat(7, baseColor.g);
    shader.setFloat(8, baseColor.b);
    shader.setFloat(9, accent.r);
    shader.setFloat(10, accent.g);
    shader.setFloat(11, accent.b);
    shader.setFloat(12, depth);

    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(_RecessedWellPainter oldDelegate) {
    return oldDelegate.shader != shader ||
        oldDelegate.isDark != isDark ||
        oldDelegate.baseColor != baseColor ||
        oldDelegate.accent != accent ||
        oldDelegate.cornerRadius != cornerRadius ||
        oldDelegate.depth != depth;
  }
}
