import 'dart:ui' as ui;
import 'package:flutter/widgets.dart';
import 'shader_palette.dart';
import 'shader_registry.dart';

class ThinFilmIridescenceCard extends StatefulWidget {
  const ThinFilmIridescenceCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.radius = 10.0,
    this.filmStrength = 1.0,
    this.baseColor,
    this.accentColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final double filmStrength;
  final Color? baseColor;
  final Color? accentColor;

  @override
  State<ThinFilmIridescenceCard> createState() =>
      _ThinFilmIridescenceCardState();
}

class _ThinFilmIridescenceCardState extends State<ThinFilmIridescenceCard>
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

    final ui.FragmentProgram? prog = ctrl?.program(ShaderId.thinFilmIridescence);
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
                  painter: _ThinFilmPainter(
                    shader: shaderFor(prog),
                    clock: _clock,
                    pointer: _ptr,
                    isDark: p.isDark,
                    radius: widget.radius,
                    strength: widget.filmStrength,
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

class _ThinFilmPainter extends CustomPainter {
  _ThinFilmPainter({
    required this.shader,
    required this.clock,
    required this.pointer,
    required this.isDark,
    required this.radius,
    required this.strength,
    required this.baseColor,
    required this.accentColor,
  }) : super(repaint: Listenable.merge([clock, pointer]));

  final ui.FragmentShader shader;
  final AnimationController clock;
  final ValueNotifier<Offset?> pointer;
  final bool isDark;
  final double radius;
  final double strength;
  final Color baseColor;
  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final Offset ptr = pointer.value ?? Offset(size.width * 0.65, size.height * 0.3);
    shader.setFloat(0, size.width);
    shader.setFloat(1, size.height);
    shader.setFloat(2, ptr.dx);
    shader.setFloat(3, ptr.dy);
    shader.setFloat(4, clock.value * 30.0);
    shader.setFloat(5, isDark ? 1.0 : 0.0);
    shader.setFloat(6, radius);
    shader.setFloat(7, strength);
    shader.setFloat(8, baseColor.r);
    shader.setFloat(9, baseColor.g);
    shader.setFloat(10, baseColor.b);
    shader.setFloat(11, accentColor.r);
    shader.setFloat(12, accentColor.g);
    shader.setFloat(13, accentColor.b);
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(_ThinFilmPainter oldDelegate) =>
      oldDelegate.shader != shader ||
      oldDelegate.isDark != isDark ||
      oldDelegate.strength != strength ||
      oldDelegate.baseColor != baseColor ||
      oldDelegate.accentColor != accentColor;
}

Offset _resolvePtr(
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

class SubsurfaceGlowButton extends StatefulWidget {
  const SubsurfaceGlowButton({
    super.key,
    required this.child,
    required this.onPressed,
    this.tint,
    this.padding = const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
    this.radius = 8.0,
    this.hovered = false,
    this.disabled = false,
  });

  final Widget child;
  final VoidCallback onPressed;
  final Color? tint;
  final EdgeInsetsGeometry padding;
  final double radius;
  final bool hovered;
  final bool disabled;

  @override
  State<SubsurfaceGlowButton> createState() => _SubsurfaceGlowButtonState();
}

class _SubsurfaceGlowButtonState extends State<SubsurfaceGlowButton>
    with CachedShaderMixin {
  final GlobalKey _boxKey = GlobalKey();
  final ValueNotifier<Offset?> _ptr = ValueNotifier<Offset?>(null);
  bool _pressed = false;
  bool _hovered = false;

  @override
  void dispose() {
    _ptr.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ShaderKitPalette p = ShaderKitPalette.of(context);
    final ShaderController? ctrl = ShaderScope.maybeOf(context);
    final Color tint = widget.tint ?? p.emerald;
    final ui.FragmentProgram? prog = ctrl?.program(ShaderId.subsurfaceGlow);

    if (prog == null || !(ctrl?.enabled ?? false)) {
      return MouseRegion(
        cursor: widget.disabled ? SystemMouseCursors.basic : SystemMouseCursors.click,
        child: GestureDetector(
          onTap: widget.disabled ? null : widget.onPressed,
          child: Container(
            padding: widget.padding,
            decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(widget.radius)),
            child: widget.child,
          ),
        ),
      );
    }

    return MouseRegion(
      cursor: widget.disabled ? SystemMouseCursors.basic : SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onHover: (e) => _ptr.value = e.localPosition,
      onExit: (_) {
        _ptr.value = null;
        setState(() => _hovered = false);
      },
      child: GestureDetector(
        onTapDown: widget.disabled ? null : (_) => setState(() => _pressed = true),
        onTapUp: widget.disabled ? null : (_) {
          setState(() => _pressed = false);
          widget.onPressed();
        },
        onTapCancel: () => setState(() => _pressed = false),
        child: ClipRRect(
          key: _boxKey,
          borderRadius: BorderRadius.circular(widget.radius),
          child: Stack(
            children: [
              Positioned.fill(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: _SubsurfacePainter(
                      shader: shaderFor(prog),
                      controller: ctrl,
                      boxKey: _boxKey,
                      pointer: _ptr,
                      hovered: widget.hovered || _hovered,
                      pressed: _pressed,
                      disabled: widget.disabled,
                      isDark: p.isDark,
                      radius: widget.radius,
                      tint: tint,
                    ),
                  ),
                ),
              ),
              Padding(padding: widget.padding, child: widget.child),
            ],
          ),
        ),
      ),
    );
  }
}

class _SubsurfacePainter extends CustomPainter {
  _SubsurfacePainter({
    required this.shader,
    required this.controller,
    required this.boxKey,
    required this.pointer,
    required this.hovered,
    required this.pressed,
    required this.disabled,
    required this.isDark,
    required this.radius,
    required this.tint,
  }) : super(repaint: Listenable.merge([pointer, controller?.globalPointer, controller]));

  final ui.FragmentShader shader;
  final ShaderController? controller;
  final GlobalKey boxKey;
  final ValueNotifier<Offset?> pointer;
  final bool hovered;
  final bool pressed;
  final bool disabled;
  final bool isDark;
  final double radius;
  final Color tint;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final Offset ptr = _resolvePtr(boxKey, controller, pointer.value, Offset(size.width * 0.5, size.height * 0.42));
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
  bool shouldRepaint(_SubsurfacePainter oldDelegate) =>
      oldDelegate.shader != shader || oldDelegate.hovered != hovered ||
      oldDelegate.pressed != pressed || oldDelegate.disabled != disabled ||
      oldDelegate.isDark != isDark || oldDelegate.tint != tint;
}
