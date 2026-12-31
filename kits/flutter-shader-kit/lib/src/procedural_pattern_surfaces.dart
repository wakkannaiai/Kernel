import 'dart:ui' as ui;
import 'package:flutter/widgets.dart';
import 'shader_palette.dart';
import 'shader_registry.dart';

class HalftoneDitherSurface extends StatefulWidget {
  const HalftoneDitherSurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 8.0,
    this.mode = 0,
    this.density = 4.0,
    this.accentOverride,
    this.baseColor,
    this.borderColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final int mode;
  final double density;
  final Color? accentOverride;
  final Color? baseColor;
  final Color? borderColor;

  @override
  State<HalftoneDitherSurface> createState() => _HalftoneDitherSurfaceState();
}

class _HalftoneDitherSurfaceState extends State<HalftoneDitherSurface>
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
    final ShaderKitPalette p = ShaderKitPalette.of(context);
    final ShaderController? ctrl = ShaderScope.maybeOf(context);
    final bool anim = ctrl?.animationsEnabled ?? true;
    if (anim && !_clock.isAnimating) _clock.repeat();
    if (!anim && _clock.isAnimating) _clock.stop();

    final ui.FragmentProgram? prog = ctrl?.program(ShaderId.halftoneDither);
    if (prog == null || !(ctrl?.enabled ?? false)) {
      return Container(
        padding: widget.padding,
        decoration: shaderKitCardDecoration(p, radius: widget.radius),
        child: widget.child,
      );
    }

    final Color accent = widget.accentOverride ?? p.accent;
    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.radius),
      child: Stack(
        children: [
          Positioned.fill(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: _HalftonePainter(
                  shader: shaderFor(prog),
                  clock: _clock,
                  mode: widget.mode,
                  density: widget.density,
                  isDark: p.isDark,
                  radius: widget.radius,
                  accent: accent,
                  baseColor: widget.baseColor ?? p.surfaceCard,
                  borderColor: widget.borderColor ?? p.borderSubtle,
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

class _HalftonePainter extends CustomPainter {
  _HalftonePainter({
    required this.shader,
    required this.clock,
    required this.mode,
    required this.density,
    required this.isDark,
    required this.radius,
    required this.accent,
    required this.baseColor,
    required this.borderColor,
  }) : super(repaint: clock);

  final ui.FragmentShader shader;
  final AnimationController clock;
  final int mode;
  final double density;
  final bool isDark;
  final double radius;
  final Color accent;
  final Color baseColor;
  final Color borderColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    shader.setFloat(0, size.width);
    shader.setFloat(1, size.height);
    shader.setFloat(2, clock.value * 24.0);
    shader.setFloat(3, mode.toDouble());
    shader.setFloat(4, density);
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
  bool shouldRepaint(_HalftonePainter oldDelegate) =>
      oldDelegate.shader != shader ||
      oldDelegate.isDark != isDark ||
      oldDelegate.mode != mode ||
      oldDelegate.density != density ||
      oldDelegate.accent != accent ||
      oldDelegate.baseColor != baseColor ||
      oldDelegate.borderColor != borderColor;
}

class ProceduralBlueprintGrid extends StatefulWidget {
  const ProceduralBlueprintGrid({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 8.0,
    this.mode = 1,
    this.accentOverride,
    this.baseColor,
    this.borderColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final int mode;
  final Color? accentOverride;
  final Color? baseColor;
  final Color? borderColor;

  @override
  State<ProceduralBlueprintGrid> createState() =>
      _ProceduralBlueprintGridState();
}

class _ProceduralBlueprintGridState extends State<ProceduralBlueprintGrid>
    with SingleTickerProviderStateMixin, CachedShaderMixin {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 40),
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

    final ui.FragmentProgram? prog = ctrl?.program(ShaderId.blueprintGrid);
    if (prog == null || !(ctrl?.enabled ?? false)) {
      return Container(
        padding: widget.padding,
        decoration: shaderKitCardDecoration(p, radius: widget.radius),
        child: widget.child,
      );
    }

    final Color accent = widget.accentOverride ?? p.accent;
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
                  painter: _BlueprintPainter(
                    shader: shaderFor(prog),
                    clock: _clock,
                    pointer: _ptr,
                    mode: widget.mode,
                    isDark: p.isDark,
                    radius: widget.radius,
                    accent: accent,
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

class _BlueprintPainter extends CustomPainter {
  _BlueprintPainter({
    required this.shader,
    required this.clock,
    required this.pointer,
    required this.mode,
    required this.isDark,
    required this.radius,
    required this.accent,
    required this.baseColor,
    required this.borderColor,
  }) : super(repaint: Listenable.merge([clock, pointer]));

  final ui.FragmentShader shader;
  final AnimationController clock;
  final ValueNotifier<Offset?> pointer;
  final int mode;
  final bool isDark;
  final double radius;
  final Color accent;
  final Color baseColor;
  final Color borderColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final Offset ptr = pointer.value ?? Offset(size.width * 0.55, size.height * 0.45);
    shader.setFloat(0, size.width);
    shader.setFloat(1, size.height);
    shader.setFloat(2, clock.value * 40.0);
    shader.setFloat(3, ptr.dx);
    shader.setFloat(4, ptr.dy);
    shader.setFloat(5, mode.toDouble());
    shader.setFloat(6, isDark ? 1.0 : 0.0);
    shader.setFloat(7, radius);
    shader.setFloat(8, accent.r);
    shader.setFloat(9, accent.g);
    shader.setFloat(10, accent.b);
    shader.setFloat(11, baseColor.r);
    shader.setFloat(12, baseColor.g);
    shader.setFloat(13, baseColor.b);
    shader.setFloat(14, borderColor.r);
    shader.setFloat(15, borderColor.g);
    shader.setFloat(16, borderColor.b);
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(_BlueprintPainter oldDelegate) =>
      oldDelegate.shader != shader ||
      oldDelegate.isDark != isDark ||
      oldDelegate.mode != mode ||
      oldDelegate.accent != accent ||
      oldDelegate.baseColor != baseColor ||
      oldDelegate.borderColor != borderColor;
}
