import 'dart:ui' as ui;
import 'package:flutter/widgets.dart';
import 'shader_palette.dart';
import 'shader_registry.dart';

class MicaAmbientBackground extends StatefulWidget {
  const MicaAmbientBackground({
    super.key,
    this.animate,
    this.overrideGrain,
    this.overrideGlow,
    this.forceEnabled,
  });

  final bool? animate;
  final double? overrideGrain;
  final double? overrideGlow;
  final bool? forceEnabled;

  @override
  State<MicaAmbientBackground> createState() => _MicaAmbientBackgroundState();
}

class _MicaAmbientBackgroundState extends State<MicaAmbientBackground>
    with SingleTickerProviderStateMixin, CachedShaderMixin {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 60),
  );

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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ShaderController? controller = ShaderScope.maybeOf(context);
    final bool shouldAnimate =
        widget.animate ?? (controller?.animationsEnabled ?? true);
    _syncClock(shouldAnimate);

    final ShaderKitPalette p = ShaderKitPalette.of(context);
    final ui.FragmentProgram? program = controller?.micaProgram;
    final bool active = (widget.forceEnabled ?? (controller?.enabled ?? false)) &&
        program != null;

    if (!active || controller == null) {
      return ColoredBox(color: p.micaCanvas);
    }

    return RepaintBoundary(
      child: CustomPaint(
        painter: _MicaPainter(
          shader: shaderFor(program),
          clock: _clock,
          controller: controller,
          isDark: p.isDark,
          fallbackColor: p.micaCanvas,
          accentColor: p.accent,
          secondaryAccentColor: p.accentSecondary,
          overrideGrain: widget.overrideGrain,
          overrideGlow: widget.overrideGlow,
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _MicaPainter extends CustomPainter {
  _MicaPainter({
    required this.shader,
    required this.clock,
    required this.controller,
    required this.isDark,
    required this.fallbackColor,
    required this.accentColor,
    required this.secondaryAccentColor,
    this.overrideGrain,
    this.overrideGlow,
  }) : super(repaint: Listenable.merge([clock, controller]));

  final ui.FragmentShader shader;
  final AnimationController clock;
  final ShaderController controller;
  final bool isDark;
  final Color fallbackColor;
  final Color accentColor;
  final Color secondaryAccentColor;
  final double? overrideGrain;
  final double? overrideGlow;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final Rect rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = fallbackColor);

    shader.setFloat(0, size.width);
    shader.setFloat(1, size.height);
    shader.setFloat(2, clock.value * 60.0);
    shader.setFloat(3, isDark ? 1.0 : 0.0);
    shader.setFloat(4, overrideGrain ?? controller.grainStrength);
    shader.setFloat(5, overrideGlow ?? controller.glowStrength);
    shader.setFloat(6, fallbackColor.r);
    shader.setFloat(7, fallbackColor.g);
    shader.setFloat(8, fallbackColor.b);
    shader.setFloat(9, accentColor.r);
    shader.setFloat(10, accentColor.g);
    shader.setFloat(11, accentColor.b);
    shader.setFloat(12, secondaryAccentColor.r);
    shader.setFloat(13, secondaryAccentColor.g);
    shader.setFloat(14, secondaryAccentColor.b);
    canvas.drawRect(rect, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(_MicaPainter oldDelegate) {
    return oldDelegate.shader != shader ||
        oldDelegate.isDark != isDark ||
        oldDelegate.fallbackColor != fallbackColor ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.secondaryAccentColor != secondaryAccentColor ||
        oldDelegate.overrideGrain != overrideGrain ||
        oldDelegate.overrideGlow != overrideGlow;
  }
}

class SpecularSurfaceCard extends StatefulWidget {
  const SpecularSurfaceCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 8.0,
    this.surfaceColor,
    this.borderColor,
    this.borderWidth = 1.0,
    this.accentOverride,
    this.surfaceStyle,
    this.forceShaderEnabled,
    this.fallbackLocalPointer,
    this.elevated = true,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? surfaceColor;
  final Color? borderColor;
  final double borderWidth;
  final Color? accentOverride;
  final int? surfaceStyle;
  final bool? forceShaderEnabled;
  final Offset? fallbackLocalPointer;
  final bool elevated;

  @override
  State<SpecularSurfaceCard> createState() => _SpecularSurfaceCardState();
}

class _SpecularSurfaceCardState extends State<SpecularSurfaceCard>
    with CachedShaderMixin {
  final GlobalKey _boxKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final ShaderKitPalette p = ShaderKitPalette.of(context);
    final ShaderController? controller = ShaderScope.maybeOf(context);
    final ui.FragmentProgram? program = controller?.specularProgram;
    final bool shaderActive =
        (widget.forceShaderEnabled ?? (controller?.enabled ?? false)) &&
            program != null;

    return Container(
      key: _boxKey,
      decoration: shaderKitCardDecoration(
        p,
        surfaceColor: widget.surfaceColor,
        borderColor: widget.borderColor,
        borderWidth: widget.borderWidth,
        radius: widget.radius,
        elevated: widget.elevated,
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          if (shaderActive && controller != null)
            Positioned.fill(
              child: IgnorePointer(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: _SpecularBorderPainter(
                      shader: shaderFor(program),
                      controller: controller,
                      boxKey: _boxKey,
                      cornerRadius: widget.radius,
                      isDark: p.isDark,
                      accent: widget.accentOverride ?? p.accent,
                      surfaceStyle: widget.surfaceStyle ?? p.cardSurfaceStyle,
                      fallbackLocalPointer: widget.fallbackLocalPointer,
                    ),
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
    );
  }
}

class _SpecularBorderPainter extends CustomPainter {
  _SpecularBorderPainter({
    required this.shader,
    required this.controller,
    required this.boxKey,
    required this.cornerRadius,
    required this.isDark,
    required this.accent,
    required this.surfaceStyle,
    this.fallbackLocalPointer,
  }) : super(repaint: Listenable.merge([controller.globalPointer, controller]));

  final ui.FragmentShader shader;
  final ShaderController controller;
  final GlobalKey boxKey;
  final double cornerRadius;
  final bool isDark;
  final Color accent;
  final int surfaceStyle;
  final Offset? fallbackLocalPointer;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    Offset localPtr = fallbackLocalPointer ?? const Offset(-9999, -9999);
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
    shader.setFloat(4, controller.specularRadius);
    shader.setFloat(5, cornerRadius);
    shader.setFloat(6, isDark ? 1.0 : 0.0);
    shader.setFloat(7, controller.specularIntensity);
    shader.setFloat(8, accent.r);
    shader.setFloat(9, accent.g);
    shader.setFloat(10, accent.b);
    shader.setFloat(11, surfaceStyle.toDouble());

    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(_SpecularBorderPainter oldDelegate) {
    return oldDelegate.shader != shader ||
        oldDelegate.isDark != isDark ||
        oldDelegate.accent != accent ||
        oldDelegate.cornerRadius != cornerRadius ||
        oldDelegate.surfaceStyle != surfaceStyle ||
        oldDelegate.fallbackLocalPointer != fallbackLocalPointer;
  }
}
