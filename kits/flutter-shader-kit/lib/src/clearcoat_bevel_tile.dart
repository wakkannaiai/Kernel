import 'dart:ui' as ui;
import 'package:flutter/widgets.dart';
import 'shader_palette.dart';
import 'shader_registry.dart';

Offset _resolveTilePtr(
  GlobalKey key,
  ShaderController? ctrl,
  Offset? localPtr,
  Offset fallback,
) {
  if (localPtr != null) return localPtr;
  final Offset? globalPos = ctrl?.globalPointer.value;
  if (globalPos != null) {
    final RenderObject? ro = key.currentContext?.findRenderObject();
    if (ro is RenderBox && ro.hasSize && ro.attached) {
      return ro.globalToLocal(globalPos);
    }
  }
  return fallback;
}

class ClearcoatBevelTile extends StatefulWidget {
  const ClearcoatBevelTile({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.radius = 10.0,
    this.bevelWidth = 14.0,
    this.baseColor,
    this.accentColor,
    this.hovered = false,
    this.pressed = false,
    this.disabled = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final double bevelWidth;
  final Color? baseColor;
  final Color? accentColor;
  final bool hovered;
  final bool pressed;
  final bool disabled;

  @override
  State<ClearcoatBevelTile> createState() => _ClearcoatBevelTileState();
}

class _ClearcoatBevelTileState extends State<ClearcoatBevelTile>
    with CachedShaderMixin {
  final GlobalKey _boxKey = GlobalKey();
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
    final ui.FragmentProgram? prog = ctrl?.program(ShaderId.clearcoatBevel);

    if (prog == null || !(ctrl?.enabled ?? false)) {
      return Container(
        padding: widget.padding,
        decoration: shaderKitCardDecoration(p, surfaceColor: widget.baseColor, radius: widget.radius),
        child: widget.child,
      );
    }

    return MouseRegion(
      onHover: (e) => _ptr.value = e.localPosition,
      onExit: (_) => _ptr.value = null,
      child: ClipRRect(
        key: _boxKey,
        borderRadius: BorderRadius.circular(widget.radius),
        child: Stack(
          children: [
            Positioned.fill(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _ClearcoatPainter(
                    shader: shaderFor(prog),
                    controller: ctrl,
                    boxKey: _boxKey,
                    pointer: _ptr,
                    isDark: p.isDark,
                    radius: widget.radius,
                    bevelWidth: widget.bevelWidth,
                    baseColor: widget.baseColor ?? p.surfaceCard,
                    accentColor: widget.accentColor ?? p.accent,
                    hovered: widget.hovered,
                    pressed: widget.pressed,
                    disabled: widget.disabled,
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

class _ClearcoatPainter extends CustomPainter {
  _ClearcoatPainter({
    required this.shader,
    required this.controller,
    required this.boxKey,
    required this.pointer,
    required this.isDark,
    required this.radius,
    required this.bevelWidth,
    required this.baseColor,
    required this.accentColor,
    required this.hovered,
    required this.pressed,
    required this.disabled,
  }) : super(repaint: Listenable.merge([pointer, controller?.globalPointer, controller]));

  final ui.FragmentShader shader;
  final ShaderController? controller;
  final GlobalKey boxKey;
  final ValueNotifier<Offset?> pointer;
  final bool isDark;
  final double radius;
  final double bevelWidth;
  final Color baseColor;
  final Color accentColor;
  final bool hovered;
  final bool pressed;
  final bool disabled;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final Offset ptr = _resolveTilePtr(boxKey, controller, pointer.value, Offset(size.width * 0.28, size.height * 0.22));
    shader.setFloat(0, size.width);
    shader.setFloat(1, size.height);
    shader.setFloat(2, ptr.dx);
    shader.setFloat(3, ptr.dy);
    shader.setFloat(4, isDark ? 1.0 : 0.0);
    shader.setFloat(5, radius);
    shader.setFloat(6, bevelWidth);
    shader.setFloat(7, baseColor.r);
    shader.setFloat(8, baseColor.g);
    shader.setFloat(9, baseColor.b);
    shader.setFloat(10, hovered ? 1.0 : 0.0);
    shader.setFloat(11, pressed ? 1.0 : 0.0);
    shader.setFloat(12, disabled ? 1.0 : 0.0);
    shader.setFloat(13, accentColor.r);
    shader.setFloat(14, accentColor.g);
    shader.setFloat(15, accentColor.b);
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(_ClearcoatPainter oldDelegate) =>
      oldDelegate.shader != shader || oldDelegate.isDark != isDark ||
      oldDelegate.bevelWidth != bevelWidth || oldDelegate.baseColor != baseColor ||
      oldDelegate.accentColor != accentColor || oldDelegate.hovered != hovered ||
      oldDelegate.pressed != pressed || oldDelegate.disabled != disabled;
}
