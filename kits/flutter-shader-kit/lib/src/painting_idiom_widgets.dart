import 'dart:ui' as ui;
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/widgets.dart';
import 'package:flutter_shaders/flutter_shaders.dart' show AnimatedSampler;
import 'shader_palette.dart';
import 'shader_registry.dart';

/// Edge-preserving Kuwahara oil-paint brush filter implemented via invariant
/// `AnimatedSampler(enabled: active)` so toggling NEVER resets child `State`.
/// Apply strictly to artwork/CG layers (never over crisp body typography).
class KuwaharaPainterlyOverlay extends StatefulWidget {
  const KuwaharaPainterlyOverlay({
    super.key,
    required this.enabled,
    required this.child,
    this.brushRadius = 2.6,
    this.strength = 0.88,
    this.canvasTooth = 0.55,
  });

  final bool enabled;
  final Widget child;
  final double brushRadius;
  final double strength;
  final double canvasTooth;

  @override
  State<KuwaharaPainterlyOverlay> createState() =>
      _KuwaharaPainterlyOverlayState();
}

class _KuwaharaPainterlyOverlayState extends State<KuwaharaPainterlyOverlay>
    with CachedShaderMixin {
  @override
  Widget build(BuildContext context) {
    final ctrl = ShaderScope.maybeOf(context);
    final ui.FragmentProgram? prog = ctrl?.program(ShaderId.kuwaharaPainterly);
    final bool active =
        widget.enabled && prog != null && (ctrl?.enabled ?? false);

    return RepaintBoundary(
      child: AnimatedSampler(
        (ui.Image image, Size size, Canvas canvas) {
          if (!active || size.isEmpty) return;
          final ui.FragmentShader shader = shaderFor(prog);
          shader.setFloat(0, size.width);
          shader.setFloat(1, size.height);
          shader.setFloat(2, widget.brushRadius.clamp(0.5, 5.0));
          shader.setFloat(3, widget.strength.clamp(0.0, 1.0));
          shader.setFloat(4, widget.canvasTooth.clamp(0.0, 1.0));
          shader.setImageSampler(0, image);
          canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
        },
        enabled: active,
        child: widget.child,
      ),
    );
  }
}

/// Shared pointer-reactive wrapper for the 4 NPR painting idiom surfaces
/// (平涂 / 赛璐璐 / 半厚涂 / 厚涂).
class _IdiomShaderSurface extends StatefulWidget {
  const _IdiomShaderSurface({
    required this.shaderId,
    required this.fallbackColor,
    required this.fallbackBorder,
    required this.colorSignature,
    required this.padding,
    required this.writeUniforms,
    required this.child,
  });

  final ShaderId shaderId;
  final Color fallbackColor;
  final Color fallbackBorder;
  final List<Color> colorSignature;
  final EdgeInsetsGeometry padding;
  final void Function(ui.FragmentShader shader, Size size, Offset ptr)
      writeUniforms;
  final Widget child;

  @override
  State<_IdiomShaderSurface> createState() => _IdiomShaderSurfaceState();
}

class _IdiomShaderSurfaceState extends State<_IdiomShaderSurface>
    with CachedShaderMixin {
  final ValueNotifier<Offset?> _ptr = ValueNotifier<Offset?>(null);

  @override
  void dispose() {
    _ptr.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = ShaderScope.maybeOf(context);
    final ui.FragmentProgram? prog = ctrl?.program(widget.shaderId);
    if (prog == null || !(ctrl?.enabled ?? false)) {
      return Container(
        padding: widget.padding,
        decoration: BoxDecoration(
          color: widget.fallbackColor,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: widget.fallbackBorder, width: 1.5),
        ),
        child: widget.child,
      );
    }

    return MouseRegion(
      onHover: (e) => _ptr.value = e.localPosition,
      onExit: (_) => _ptr.value = null,
      child: CustomPaint(
        painter: _IdiomPainter(
          shader: shaderFor(prog),
          pointer: _ptr,
          colorSignature: widget.colorSignature,
          writeUniforms: widget.writeUniforms,
        ),
        child: Padding(padding: widget.padding, child: widget.child),
      ),
    );
  }
}

class _IdiomPainter extends CustomPainter {
  _IdiomPainter({
    required this.shader,
    required this.pointer,
    required this.colorSignature,
    required this.writeUniforms,
  }) : super(repaint: pointer);

  final ui.FragmentShader shader;
  final ValueNotifier<Offset?> pointer;
  final List<Color> colorSignature;
  final void Function(ui.FragmentShader shader, Size size, Offset ptr)
      writeUniforms;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final Offset ptr =
        pointer.value ?? Offset(size.width * 0.28, size.height * 0.24);
    writeUniforms(shader, size, ptr);
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(_IdiomPainter old) =>
      old.shader != shader || !listEquals(old.colorSignature, colorSignature);
}

class FlatGraphicSurface extends StatelessWidget {
  const FlatGraphicSurface({
    super.key,
    required this.child,
    this.baseColor,
    this.tintColor,
    this.outlineColor,
    this.padding = const EdgeInsets.all(14),
  });

  final Widget child;
  final Color? baseColor;
  final Color? tintColor;
  final Color? outlineColor;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final ShaderKitPalette p = ShaderKitPalette.of(context);
    final Color base = baseColor ?? p.surfaceCard;
    final Color tint = tintColor ?? Color.lerp(p.surfaceCard, p.accent, 0.28)!;
    final Color outline = outlineColor ?? p.outline;
    return _IdiomShaderSurface(
      shaderId: ShaderId.flatGraphicSurface,
      fallbackColor: base,
      fallbackBorder: outline,
      colorSignature: [base, tint, outline],
      padding: padding,
      writeUniforms: (s, size, ptr) {
        s.setFloat(0, size.width);
        s.setFloat(1, size.height);
        s.setFloat(2, ptr.dx);
        s.setFloat(3, ptr.dy);
        s.setFloat(4, base.r);
        s.setFloat(5, base.g);
        s.setFloat(6, base.b);
        s.setFloat(7, tint.r);
        s.setFloat(8, tint.g);
        s.setFloat(9, tint.b);
        s.setFloat(10, outline.r);
        s.setFloat(11, outline.g);
        s.setFloat(12, outline.b);
      },
      child: child,
    );
  }
}

class CelShadedSurface extends StatelessWidget {
  const CelShadedSurface({
    super.key,
    required this.child,
    this.baseColor,
    this.terminatorColor,
    this.shadowColor,
    this.halftone = 0.65,
    this.padding = const EdgeInsets.all(14),
  });

  final Widget child;
  final Color? baseColor;
  final Color? terminatorColor;
  final Color? shadowColor;
  final double halftone;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final ShaderKitPalette p = ShaderKitPalette.of(context);
    final Color base = baseColor ?? p.surfaceCard;
    final Color terminator = terminatorColor ?? p.accent;
    final Color shadow = shadowColor ?? p.accentSecondary;
    return _IdiomShaderSurface(
      shaderId: ShaderId.celShadedSurface,
      fallbackColor: base,
      fallbackBorder: shadow,
      colorSignature: [base, terminator, shadow],
      padding: padding,
      writeUniforms: (s, size, ptr) {
        s.setFloat(0, size.width);
        s.setFloat(1, size.height);
        s.setFloat(2, ptr.dx);
        s.setFloat(3, ptr.dy);
        s.setFloat(4, base.r);
        s.setFloat(5, base.g);
        s.setFloat(6, base.b);
        s.setFloat(7, terminator.r);
        s.setFloat(8, terminator.g);
        s.setFloat(9, terminator.b);
        s.setFloat(10, shadow.r);
        s.setFloat(11, shadow.g);
        s.setFloat(12, shadow.b);
        s.setFloat(13, halftone);
      },
      child: child,
    );
  }
}

class SemiImpastoSurface extends StatelessWidget {
  const SemiImpastoSurface({
    super.key,
    required this.child,
    this.baseColor,
    this.bounceColor,
    this.outlineColor,
    this.padding = const EdgeInsets.all(14),
  });

  final Widget child;
  final Color? baseColor;
  final Color? bounceColor;
  final Color? outlineColor;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final ShaderKitPalette p = ShaderKitPalette.of(context);
    final Color base = baseColor ?? p.surfaceCard;
    final Color bounce = bounceColor ?? p.accentSecondary;
    final Color outline = outlineColor ?? p.outline;
    return _IdiomShaderSurface(
      shaderId: ShaderId.semiImpastoSurface,
      fallbackColor: base,
      fallbackBorder: outline,
      colorSignature: [base, bounce, outline],
      padding: padding,
      writeUniforms: (s, size, ptr) {
        s.setFloat(0, size.width);
        s.setFloat(1, size.height);
        s.setFloat(2, ptr.dx);
        s.setFloat(3, ptr.dy);
        s.setFloat(4, base.r);
        s.setFloat(5, base.g);
        s.setFloat(6, base.b);
        s.setFloat(7, bounce.r);
        s.setFloat(8, bounce.g);
        s.setFloat(9, bounce.b);
        s.setFloat(10, outline.r);
        s.setFloat(11, outline.g);
        s.setFloat(12, outline.b);
      },
      child: child,
    );
  }
}

class ImpastoOilSurface extends StatelessWidget {
  const ImpastoOilSurface({
    super.key,
    required this.child,
    this.warmColor,
    this.coolColor,
    this.ridgeStrength = 1.0,
    this.canvasStrength = 0.85,
    this.padding = const EdgeInsets.all(14),
  });

  final Widget child;
  final Color? warmColor;
  final Color? coolColor;
  final double ridgeStrength;
  final double canvasStrength;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final ShaderKitPalette p = ShaderKitPalette.of(context);
    final Color warm = warmColor ?? Color.lerp(p.surfaceCard, p.accent, 0.25)!;
    final Color cool = coolColor ?? p.accentSecondary;
    return _IdiomShaderSurface(
      shaderId: ShaderId.impastoOilSurface,
      fallbackColor: warm,
      fallbackBorder: cool,
      colorSignature: [warm, cool],
      padding: padding,
      writeUniforms: (s, size, ptr) {
        s.setFloat(0, size.width);
        s.setFloat(1, size.height);
        s.setFloat(2, ptr.dx);
        s.setFloat(3, ptr.dy);
        s.setFloat(4, warm.r);
        s.setFloat(5, warm.g);
        s.setFloat(6, warm.b);
        s.setFloat(7, cool.r);
        s.setFloat(8, cool.g);
        s.setFloat(9, cool.b);
        s.setFloat(10, ridgeStrength);
        s.setFloat(11, canvasStrength);
        s.setFloat(12, 0.0);
      },
      child: child,
    );
  }
}
