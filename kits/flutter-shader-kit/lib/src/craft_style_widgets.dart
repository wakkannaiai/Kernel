import 'dart:ui' as ui;
import 'package:flutter/widgets.dart';
import 'shader_palette.dart';
import 'shader_registry.dart';

/// Shared pointer-reactive cached shader wrapper for the 7 craft-style card surfaces.
class _CraftStyleSurface extends StatefulWidget {
  const _CraftStyleSurface({
    required this.shaderId,
    required this.baseColor,
    required this.accentColor,
    required this.outlineColor,
    required this.borderRadius,
    required this.padding,
    required this.child,
  });

  final ShaderId shaderId;
  final Color baseColor;
  final Color accentColor;
  final Color outlineColor;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final Widget child;

  @override
  State<_CraftStyleSurface> createState() => _CraftStyleSurfaceState();
}

class _CraftStyleSurfaceState extends State<_CraftStyleSurface>
    with CachedShaderMixin {
  final ValueNotifier<Offset?> _ptr = ValueNotifier<Offset?>(null);

  @override
  void dispose() {
    _ptr.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ShaderController? ctrl = ShaderScope.maybeOf(context);
    final ui.FragmentProgram? prog = ctrl?.program(widget.shaderId);
    if (prog == null || !(ctrl?.enabled ?? false)) {
      return Container(
        padding: widget.padding,
        decoration: BoxDecoration(
          color: widget.baseColor,
          borderRadius: BorderRadius.circular(widget.borderRadius),
          border: Border.all(
            color: widget.outlineColor.withValues(alpha: 0.65),
            width: 1.5,
          ),
        ),
        child: widget.child,
      );
    }

    return MouseRegion(
      onHover: (e) => _ptr.value = e.localPosition,
      onExit: (_) => _ptr.value = null,
      child: CustomPaint(
        painter: _CraftStylePainter(
          shader: shaderFor(prog),
          pointer: _ptr,
          baseColor: widget.baseColor,
          accentColor: widget.accentColor,
          outlineColor: widget.outlineColor,
        ),
        child: Padding(padding: widget.padding, child: widget.child),
      ),
    );
  }
}

class _CraftStylePainter extends CustomPainter {
  _CraftStylePainter({
    required this.shader,
    required this.pointer,
    required this.baseColor,
    required this.accentColor,
    required this.outlineColor,
  }) : super(repaint: pointer);

  final ui.FragmentShader shader;
  final ValueNotifier<Offset?> pointer;
  final Color baseColor;
  final Color accentColor;
  final Color outlineColor;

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
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(_CraftStylePainter old) {
    return old.shader != shader ||
        old.baseColor != baseColor ||
        old.accentColor != accentColor ||
        old.outlineColor != outlineColor;
  }
}

/// Inflatable matte silicone / tactile clay squircle surface inheriting [ShaderKitTheme] by default.
class ClaySoftEmbossSurface extends StatelessWidget {
  const ClaySoftEmbossSurface({
    super.key,
    required this.child,
    this.baseColor,
    this.accentColor,
    this.outlineColor,
    this.borderRadius,
    this.padding = const EdgeInsets.all(14),
  });

  final Widget child;
  final Color? baseColor;
  final Color? accentColor;
  final Color? outlineColor;
  final double? borderRadius;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final ShaderKitPalette p = ShaderKitPalette.of(context);
    return _CraftStyleSurface(
      shaderId: ShaderId.claySoftEmboss,
      baseColor: baseColor ?? p.surfaceCard,
      accentColor: accentColor ?? p.accent,
      outlineColor: outlineColor ?? p.outline,
      borderRadius: borderRadius ?? 18,
      padding: padding,
      child: child,
    );
  }
}

/// Neo-brutalist Risograph card with offset secondary ink misregistration.
class RisoMisregisterCard extends StatelessWidget {
  const RisoMisregisterCard({
    super.key,
    required this.child,
    this.baseColor,
    this.accentColor,
    this.outlineColor,
    this.borderRadius,
    this.padding = const EdgeInsets.all(14),
  });

  final Widget child;
  final Color? baseColor;
  final Color? accentColor;
  final Color? outlineColor;
  final double? borderRadius;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final ShaderKitPalette p = ShaderKitPalette.of(context);
    return _CraftStyleSurface(
      shaderId: ShaderId.risoMisregisterCard,
      baseColor: baseColor ?? p.surfaceCard,
      accentColor: accentColor ?? p.accent,
      outlineColor: outlineColor ?? p.ink,
      borderRadius: borderRadius ?? 2,
      padding: padding,
      child: child,
    );
  }
}

/// East Asian sumi-e ink-wash card with feathered brush perimeter.
class SumieInkBleedSurface extends StatelessWidget {
  const SumieInkBleedSurface({
    super.key,
    required this.child,
    this.baseColor,
    this.accentColor,
    this.outlineColor,
    this.borderRadius,
    this.padding = const EdgeInsets.all(14),
  });

  final Widget child;
  final Color? baseColor;
  final Color? accentColor;
  final Color? outlineColor;
  final double? borderRadius;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final ShaderKitPalette p = ShaderKitPalette.of(context);
    return _CraftStyleSurface(
      shaderId: ShaderId.sumieInkBleed,
      baseColor: baseColor ?? p.surfaceCard,
      accentColor: accentColor ?? p.accent,
      outlineColor: outlineColor ?? p.ink,
      borderRadius: borderRadius ?? 8,
      padding: padding,
      child: child,
    );
  }
}

/// Steampunk / artisan double-mitered brushed patina brass bevel card.
class PatinaBrassBevelCard extends StatelessWidget {
  const PatinaBrassBevelCard({
    super.key,
    required this.child,
    this.baseColor,
    this.accentColor,
    this.outlineColor,
    this.borderRadius,
    this.padding = const EdgeInsets.all(14),
  });

  final Widget child;
  final Color? baseColor;
  final Color? accentColor;
  final Color? outlineColor;
  final double? borderRadius;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final ShaderKitPalette p = ShaderKitPalette.of(context);
    return _CraftStyleSurface(
      shaderId: ShaderId.patinaBrassBevel,
      baseColor: baseColor ?? p.surfaceCard,
      accentColor: accentColor ?? p.accent,
      outlineColor: outlineColor ?? p.outline,
      borderRadius: borderRadius ?? 6,
      padding: padding,
      child: child,
    );
  }
}

/// Retro 8-bit/16-bit stepped pixel bevel card with pure-float Bayer dither.
class PixelBevelSurface extends StatelessWidget {
  const PixelBevelSurface({
    super.key,
    required this.child,
    this.baseColor,
    this.accentColor,
    this.outlineColor,
    this.borderRadius,
    this.padding = const EdgeInsets.all(14),
  });

  final Widget child;
  final Color? baseColor;
  final Color? accentColor;
  final Color? outlineColor;
  final double? borderRadius;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final ShaderKitPalette p = ShaderKitPalette.of(context);
    return _CraftStyleSurface(
      shaderId: ShaderId.pixelBevelQuantize,
      baseColor: baseColor ?? p.surfaceCard,
      accentColor: accentColor ?? p.accent,
      outlineColor: outlineColor ?? p.borderSubtle,
      borderRadius: borderRadius ?? 0,
      padding: padding,
      child: child,
    );
  }
}

/// Dark fantasy chipped stone tablet with pointer-activated recessed rune groove.
class CarvedStoneRuneSurface extends StatelessWidget {
  const CarvedStoneRuneSurface({
    super.key,
    required this.child,
    this.baseColor,
    this.accentColor,
    this.outlineColor,
    this.borderRadius,
    this.padding = const EdgeInsets.all(14),
  });

  final Widget child;
  final Color? baseColor;
  final Color? accentColor;
  final Color? outlineColor;
  final double? borderRadius;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final ShaderKitPalette p = ShaderKitPalette.of(context);
    return _CraftStyleSurface(
      shaderId: ShaderId.carvedStoneRune,
      baseColor: baseColor ?? p.surfaceCard,
      accentColor: accentColor ?? p.accent,
      outlineColor: outlineColor ?? p.wellSurface,
      borderRadius: borderRadius ?? 6,
      padding: padding,
      child: child,
    );
  }
}

/// Hand-drawn sketchbook card with organic double-stroke wobbly ink outline.
class WobblyInkContourCard extends StatelessWidget {
  const WobblyInkContourCard({
    super.key,
    required this.child,
    this.baseColor,
    this.accentColor,
    this.outlineColor,
    this.borderRadius,
    this.padding = const EdgeInsets.all(14),
  });

  final Widget child;
  final Color? baseColor;
  final Color? accentColor;
  final Color? outlineColor;
  final double? borderRadius;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final ShaderKitPalette p = ShaderKitPalette.of(context);
    return _CraftStyleSurface(
      shaderId: ShaderId.wobblyInkContour,
      baseColor: baseColor ?? p.surfaceCard,
      accentColor: accentColor ?? p.accentSecondary,
      outlineColor: outlineColor ?? p.ink,
      borderRadius: borderRadius ?? 10,
      padding: padding,
      child: child,
    );
  }
}
