import 'dart:ui' as ui;
import 'package:flutter/widgets.dart';
import 'shader_palette.dart';
import 'shader_registry.dart';

class SdfGlobalIllumination2D extends StatefulWidget {
  const SdfGlobalIllumination2D({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.radius = 8.0,
    this.baseColor,
    this.accentColor,
    this.secondaryAccentColor,
    this.borderColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? baseColor;
  final Color? accentColor;
  final Color? secondaryAccentColor;
  final Color? borderColor;

  @override
  State<SdfGlobalIllumination2D> createState() =>
      _SdfGlobalIllumination2DState();
}

class _SdfGlobalIllumination2DState extends State<SdfGlobalIllumination2D>
    with SingleTickerProviderStateMixin, CachedShaderMixin {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 24),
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

    final ui.FragmentProgram? prog = ctrl?.program(ShaderId.sdfGlobalIllumination);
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
                  painter: _Gi2DPainter(
                    shader: shaderFor(prog),
                    clock: _clock,
                    pointer: _ptr,
                    isDark: p.isDark,
                    radius: widget.radius,
                    accent: widget.accentColor ?? p.accent,
                    accentSecondary: widget.secondaryAccentColor ?? p.accentSecondary,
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

class _Gi2DPainter extends CustomPainter {
  _Gi2DPainter({
    required this.shader,
    required this.clock,
    required this.pointer,
    required this.isDark,
    required this.radius,
    required this.accent,
    required this.accentSecondary,
    required this.baseColor,
    required this.borderColor,
  }) : super(repaint: Listenable.merge([clock, pointer]));

  final ui.FragmentShader shader;
  final AnimationController clock;
  final ValueNotifier<Offset?> pointer;
  final bool isDark;
  final double radius;
  final Color accent;
  final Color accentSecondary;
  final Color baseColor;
  final Color borderColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final Offset lp = pointer.value ?? Offset(size.width * 0.52, size.height * 0.72);
    shader.setFloat(0, size.width);
    shader.setFloat(1, size.height);
    shader.setFloat(2, lp.dx);
    shader.setFloat(3, lp.dy);
    shader.setFloat(4, clock.value * 24.0);
    shader.setFloat(5, isDark ? 1.0 : 0.0);
    shader.setFloat(6, radius);
    shader.setFloat(7, accent.r);
    shader.setFloat(8, accent.g);
    shader.setFloat(9, accent.b);
    shader.setFloat(10, accentSecondary.r);
    shader.setFloat(11, accentSecondary.g);
    shader.setFloat(12, accentSecondary.b);
    shader.setFloat(13, baseColor.r);
    shader.setFloat(14, baseColor.g);
    shader.setFloat(15, baseColor.b);
    shader.setFloat(16, borderColor.r);
    shader.setFloat(17, borderColor.g);
    shader.setFloat(18, borderColor.b);
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(_Gi2DPainter oldDelegate) =>
      oldDelegate.shader != shader ||
      oldDelegate.isDark != isDark ||
      oldDelegate.accent != accent ||
      oldDelegate.accentSecondary != accentSecondary ||
      oldDelegate.baseColor != baseColor ||
      oldDelegate.borderColor != borderColor;
}

class SdfVolumetricLightBanner extends StatefulWidget {
  const SdfVolumetricLightBanner({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.radius = 8.0,
    this.baseColor,
    this.accentColor,
    this.borderColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? baseColor;
  final Color? accentColor;
  final Color? borderColor;

  @override
  State<SdfVolumetricLightBanner> createState() =>
      _SdfVolumetricLightBannerState();
}

class _SdfVolumetricLightBannerState extends State<SdfVolumetricLightBanner>
    with SingleTickerProviderStateMixin, CachedShaderMixin {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 24),
  );
  final ValueNotifier<Offset?> _light = ValueNotifier<Offset?>(null);

  @override
  void dispose() {
    _clock.dispose();
    _light.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ShaderKitPalette p = ShaderKitPalette.of(context);
    final ShaderController? ctrl = ShaderScope.maybeOf(context);
    final bool anim = ctrl?.animationsEnabled ?? true;
    if (anim && !_clock.isAnimating) _clock.repeat();
    if (!anim && _clock.isAnimating) _clock.stop();

    final ui.FragmentProgram? prog = ctrl?.program(ShaderId.sdfVolumetricRays);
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
                  painter: _VolumetricPainter(
                    shader: shaderFor(prog),
                    clock: _clock,
                    light: _light,
                    isDark: p.isDark,
                    radius: widget.radius,
                    accent: widget.accentColor ?? p.accent,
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

class _VolumetricPainter extends CustomPainter {
  _VolumetricPainter({
    required this.shader,
    required this.clock,
    required this.light,
    required this.isDark,
    required this.radius,
    required this.accent,
    required this.baseColor,
    required this.borderColor,
  }) : super(repaint: Listenable.merge([clock, light]));

  final ui.FragmentShader shader;
  final AnimationController clock;
  final ValueNotifier<Offset?> light;
  final bool isDark;
  final double radius;
  final Color accent;
  final Color baseColor;
  final Color borderColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final Offset lp = light.value ?? Offset(size.width * 0.08, size.height * 0.16);
    shader.setFloat(0, size.width);
    shader.setFloat(1, size.height);
    shader.setFloat(2, lp.dx);
    shader.setFloat(3, lp.dy);
    shader.setFloat(4, clock.value * 24.0);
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
  bool shouldRepaint(_VolumetricPainter oldDelegate) =>
      oldDelegate.shader != shader ||
      oldDelegate.isDark != isDark ||
      oldDelegate.accent != accent ||
      oldDelegate.baseColor != baseColor ||
      oldDelegate.borderColor != borderColor;
}
