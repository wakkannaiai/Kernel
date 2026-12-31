import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/widgets.dart';
import 'shader_palette.dart';
import 'shader_registry.dart';

class AuroraGlassSurface extends StatefulWidget {
  const AuroraGlassSurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.radius = 10.0,
    this.animate,
    this.overrideWarp,
    this.overrideGlass,
    this.forceEnabled,
    this.baseColor,
    this.accentColor,
    this.secondaryAccentColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final bool? animate;
  final double? overrideWarp;
  final double? overrideGlass;
  final bool? forceEnabled;
  final Color? baseColor;
  final Color? accentColor;
  final Color? secondaryAccentColor;

  @override
  State<AuroraGlassSurface> createState() => _AuroraGlassSurfaceState();
}

class _AuroraGlassSurfaceState extends State<AuroraGlassSurface>
    with SingleTickerProviderStateMixin, CachedShaderMixin {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 40),
  );
  final ValueNotifier<Offset?> _localPointer = ValueNotifier<Offset?>(null);

  void _syncClock(bool shouldAnimate) {
    if (shouldAnimate && !_clock.isAnimating) {
      _clock.repeat();
    } else if (!shouldAnimate && _clock.isAnimating) {
      _clock.stop();
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    _localPointer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ShaderKitPalette p = ShaderKitPalette.of(context);
    final ShaderController? controller = ShaderScope.maybeOf(context);
    final bool shouldAnimate =
        widget.animate ?? (controller?.animationsEnabled ?? true);
    _syncClock(shouldAnimate);

    final ui.FragmentProgram? program = controller?.auroraProgram;
    final bool shaderActive =
        (widget.forceEnabled ?? (controller?.enabled ?? false)) &&
            program != null;

    if (!shaderActive || controller == null) {
      return Container(
        padding: widget.padding,
        decoration: shaderKitCardDecoration(p, radius: widget.radius),
        child: widget.child,
      );
    }

    return MouseRegion(
      onHover: (event) => _localPointer.value = event.localPosition,
      onExit: (_) => _localPointer.value = null,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(widget.radius),
        child: Stack(
          children: [
            Positioned.fill(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _AuroraPainter(
                    shader: shaderFor(program),
                    clock: _clock,
                    pointer: _localPointer,
                    controller: controller,
                    cornerRadius: widget.radius,
                    isDark: p.isDark,
                    fallbackColor: widget.baseColor ?? p.surfaceCard,
                    accentColor: widget.accentColor ?? p.accent,
                    secondaryAccentColor: widget.secondaryAccentColor ?? p.accentSecondary,
                    overrideWarp: widget.overrideWarp,
                    overrideGlass: widget.overrideGlass,
                  ),
                ),
              ),
            ),
            Padding(
              padding: widget.padding,
              child: widget.child,
            ),
          ],
        ),
      ),
    );
  }
}

class _AuroraPainter extends CustomPainter {
  _AuroraPainter({
    required this.shader,
    required this.clock,
    required this.pointer,
    required this.controller,
    required this.cornerRadius,
    required this.isDark,
    required this.fallbackColor,
    required this.accentColor,
    required this.secondaryAccentColor,
    this.overrideWarp,
    this.overrideGlass,
  }) : super(repaint: Listenable.merge([clock, pointer, controller]));

  final ui.FragmentShader shader;
  final AnimationController clock;
  final ValueNotifier<Offset?> pointer;
  final ShaderController controller;
  final double cornerRadius;
  final bool isDark;
  final Color fallbackColor;
  final Color accentColor;
  final Color secondaryAccentColor;
  final double? overrideWarp;
  final double? overrideGlass;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final Rect rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = fallbackColor);

    final double seconds = clock.value * 40.0;
    final Offset autoPtr = Offset(
      size.width * (0.5 + 0.24 * math.sin(seconds * 0.22)),
      size.height * (0.45 + 0.22 * math.cos(seconds * 0.17)),
    );
    final Offset ptr = pointer.value ?? autoPtr;

    shader.setFloat(0, size.width);
    shader.setFloat(1, size.height);
    shader.setFloat(2, seconds);
    shader.setFloat(3, ptr.dx);
    shader.setFloat(4, ptr.dy);
    shader.setFloat(5, cornerRadius);
    shader.setFloat(6, isDark ? 1.0 : 0.0);
    shader.setFloat(7, overrideWarp ?? controller.auroraWarp);
    shader.setFloat(8, overrideGlass ?? controller.glassRim);
    shader.setFloat(9, fallbackColor.r);
    shader.setFloat(10, fallbackColor.g);
    shader.setFloat(11, fallbackColor.b);
    shader.setFloat(12, accentColor.r);
    shader.setFloat(13, accentColor.g);
    shader.setFloat(14, accentColor.b);
    shader.setFloat(15, secondaryAccentColor.r);
    shader.setFloat(16, secondaryAccentColor.g);
    shader.setFloat(17, secondaryAccentColor.b);

    canvas.drawRect(rect, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(_AuroraPainter oldDelegate) {
    return oldDelegate.shader != shader ||
        oldDelegate.isDark != isDark ||
        oldDelegate.fallbackColor != fallbackColor ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.secondaryAccentColor != secondaryAccentColor ||
        oldDelegate.cornerRadius != cornerRadius ||
        oldDelegate.overrideWarp != overrideWarp ||
        oldDelegate.overrideGlass != overrideGlass;
  }
}
