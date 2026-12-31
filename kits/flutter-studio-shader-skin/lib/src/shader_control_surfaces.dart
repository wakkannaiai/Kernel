import 'dart:ui' as ui;
import 'package:flutter/widgets.dart';
import 'package:flutter_shader_kit/flutter_shader_kit.dart';

Offset _resolveLocalPointer(
  GlobalKey key,
  ShaderController? ctrl,
  Offset? hoverLocal,
  Offset fallback,
) {
  if (hoverLocal != null) return hoverLocal;
  final Offset? globalPos = ctrl?.globalPointer.value;
  if (globalPos != null) {
    final RenderObject? ro = key.currentContext?.findRenderObject();
    if (ro is RenderBox && ro.hasSize && ro.attached) {
      return ro.globalToLocal(globalPos);
    }
  }
  return fallback;
}

Widget _pointerShaderChrome({
  required GlobalKey boxKey,
  required ValueNotifier<Offset?> hoverPtr,
  required double radius,
  required CustomPainter painter,
  required Widget child,
}) {
  return MouseRegion(
    onHover: (e) => hoverPtr.value = e.localPosition,
    onExit: (_) => hoverPtr.value = null,
    child: ClipRRect(
      key: boxKey,
      borderRadius: BorderRadius.circular(radius),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(child: CustomPaint(painter: painter)),
            ),
          ),
          child,
        ],
      ),
    ),
  );
}

/// Interactive `clearcoat_bevel.frag` wrapper synchronized to `ShaderController.globalPointer`.
class ShaderBevelSurface extends StatefulWidget {
  const ShaderBevelSurface({
    super.key,
    required this.child,
    required this.radius,
    required this.bevelWidth,
    required this.baseColor,
    required this.accentColor,
    required this.hovered,
    required this.pressed,
    required this.disabled,
    this.outlined = false,
  });

  final Widget child;
  final double radius;
  final double bevelWidth;
  final Color baseColor;
  final Color accentColor;
  final bool hovered;
  final bool pressed;
  final bool disabled;
  final bool outlined;

  @override
  State<ShaderBevelSurface> createState() => _ShaderBevelSurfaceState();
}

class _ShaderBevelSurfaceState extends State<ShaderBevelSurface>
    with CachedShaderMixin {
  final GlobalKey _boxKey = GlobalKey();
  final ValueNotifier<Offset?> _hoverPtr = ValueNotifier<Offset?>(null);

  @override
  void dispose() {
    _hoverPtr.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = ShaderKitPalette.of(context);
    final ctrl = ShaderScope.maybeOf(context);
    final ui.FragmentProgram? prog = ctrl?.program(ShaderId.clearcoatBevel);

    if (prog == null || ctrl == null || !ctrl.enabled) {
      return Container(
        decoration: BoxDecoration(
          color: widget.outlined ? const Color(0x00000000) : widget.baseColor,
          borderRadius: BorderRadius.circular(widget.radius),
          border: Border.all(
            color: widget.disabled ? p.borderSubtle : widget.accentColor.withValues(alpha: 0.5),
          ),
        ),
        child: widget.child,
      );
    }

    Widget body = _pointerShaderChrome(
      boxKey: _boxKey,
      hoverPtr: _hoverPtr,
      radius: widget.radius,
      painter: _BevelPainter(
        shader: shaderFor(prog),
        controller: ctrl,
        boxKey: _boxKey,
        hoverPtr: _hoverPtr,
        isDark: p.isDark,
        radius: widget.radius,
        bevelWidth: widget.bevelWidth,
        baseColor: widget.baseColor,
        accentColor: widget.accentColor,
        hovered: widget.hovered,
        pressed: widget.pressed,
        disabled: widget.disabled,
      ),
      child: widget.child,
    );

    if (widget.outlined) {
      body = DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.radius),
          border: Border.all(
            color: widget.disabled
                ? p.borderSubtle
                : widget.accentColor.withValues(alpha: widget.hovered ? 0.85 : 0.58),
            width: 1.2,
          ),
        ),
        child: body,
      );
    }
    return body;
  }
}

/// Interactive `subsurface_glow.frag` wrapper synchronized to `ShaderController.globalPointer`.
class ShaderSubsurfaceSurface extends StatefulWidget {
  const ShaderSubsurfaceSurface({
    super.key,
    required this.child,
    required this.radius,
    required this.tint,
    required this.hovered,
    required this.pressed,
    required this.disabled,
  });

  final Widget child;
  final double radius;
  final Color tint;
  final bool hovered;
  final bool pressed;
  final bool disabled;

  @override
  State<ShaderSubsurfaceSurface> createState() => _ShaderSubsurfaceSurfaceState();
}

class _ShaderSubsurfaceSurfaceState extends State<ShaderSubsurfaceSurface>
    with CachedShaderMixin {
  final GlobalKey _boxKey = GlobalKey();
  final ValueNotifier<Offset?> _hoverPtr = ValueNotifier<Offset?>(null);

  @override
  void dispose() {
    _hoverPtr.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = ShaderKitPalette.of(context);
    final ctrl = ShaderScope.maybeOf(context);
    final ui.FragmentProgram? prog = ctrl?.program(ShaderId.subsurfaceGlow);

    if (prog == null || ctrl == null || !ctrl.enabled) {
      return Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: widget.disabled ? p.borderSubtle : widget.tint,
          borderRadius: BorderRadius.circular(widget.radius),
        ),
        child: widget.child,
      );
    }

    return _pointerShaderChrome(
      boxKey: _boxKey,
      hoverPtr: _hoverPtr,
      radius: widget.radius,
      painter: _SubsurfacePainter(
        shader: shaderFor(prog),
        controller: ctrl,
        boxKey: _boxKey,
        hoverPtr: _hoverPtr,
        isDark: p.isDark,
        radius: widget.radius,
        tint: widget.tint,
        hovered: widget.hovered,
        pressed: widget.pressed,
        disabled: widget.disabled,
      ),
      child: widget.child,
    );
  }
}

class _BevelPainter extends CustomPainter {
  _BevelPainter({
    required this.shader,
    required this.controller,
    required this.boxKey,
    required this.hoverPtr,
    required this.isDark,
    required this.radius,
    required this.bevelWidth,
    required this.baseColor,
    required this.accentColor,
    required this.hovered,
    required this.pressed,
    required this.disabled,
  }) : super(repaint: Listenable.merge([hoverPtr, controller.globalPointer, controller]));

  final ui.FragmentShader shader;
  final ShaderController controller;
  final GlobalKey boxKey;
  final ValueNotifier<Offset?> hoverPtr;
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
    final ptr = _resolveLocalPointer(boxKey, controller, hoverPtr.value, Offset(size.width * 0.28, size.height * 0.22));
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
  bool shouldRepaint(_BevelPainter old) =>
      old.shader != shader || old.isDark != isDark || old.radius != radius ||
      old.bevelWidth != bevelWidth || old.baseColor != baseColor ||
      old.accentColor != accentColor || old.hovered != hovered ||
      old.pressed != pressed || old.disabled != disabled;
}

class _SubsurfacePainter extends CustomPainter {
  _SubsurfacePainter({
    required this.shader,
    required this.controller,
    required this.boxKey,
    required this.hoverPtr,
    required this.isDark,
    required this.radius,
    required this.tint,
    required this.hovered,
    required this.pressed,
    required this.disabled,
  }) : super(repaint: Listenable.merge([hoverPtr, controller.globalPointer, controller]));

  final ui.FragmentShader shader;
  final ShaderController controller;
  final GlobalKey boxKey;
  final ValueNotifier<Offset?> hoverPtr;
  final bool isDark;
  final double radius;
  final Color tint;
  final bool hovered;
  final bool pressed;
  final bool disabled;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final ptr = _resolveLocalPointer(boxKey, controller, hoverPtr.value, Offset(size.width * 0.5, size.height * 0.42));
    shader.setFloat(0, size.width);
    shader.setFloat(1, size.height);
    shader.setFloat(2, ptr.dx);
    shader.setFloat(3, ptr.dy);
    shader.setFloat(4, pressed ? 1.0 : 0.0);
    shader.setFloat(5, isDark ? 1.0 : 0.0);
    shader.setFloat(6, radius);
    shader.setFloat(7, tint.r);
    shader.setFloat(8, tint.g);
    shader.setFloat(9, tint.b);
    shader.setFloat(10, hovered ? 1.0 : 0.0);
    shader.setFloat(11, disabled ? 1.0 : 0.0);
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(_SubsurfacePainter old) =>
      old.shader != shader || old.isDark != isDark || old.radius != radius ||
      old.tint != tint || old.hovered != hovered || old.pressed != pressed ||
      old.disabled != disabled;
}
