import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/widgets.dart';
import 'package:flutter_fluent_studio_kit/flutter_fluent_studio_kit.dart';
import 'game_contour_path.dart';
import 'game_skin_presets.dart';

export 'game_contour_path.dart';

/// Dual-mode 9-slice frame supporting both:
/// 1) Parametric 1:1 corner-locked game frames (tactical, cosmic, Y2K skew, Art Deco, pixel),
/// 2) Optional raster `ui.Image` + `centerSlice` painted via Flutter's native 9-patch renderer.
class NineSliceGameFrame extends StatelessWidget {
  const NineSliceGameFrame({
    super.key,
    required this.style,
    required this.fillColor,
    required this.borderColor,
    required this.accentColor,
    required this.child,
    this.secondaryAccent,
    this.padding = const EdgeInsets.all(14),
    this.borderWidth = 1.4,
    this.chamfer = 11.0,
    this.highlighted = false,
    this.sliceImage,
    this.centerSlice,
    this.compact = false,
  });

  final GameFrameStyle style;
  final Color fillColor;
  final Color borderColor;
  final Color accentColor;
  final Color? secondaryAccent;
  final EdgeInsetsGeometry padding;
  final double borderWidth;
  final double chamfer;
  final bool highlighted;
  final ui.Image? sliceImage;
  final Rect? centerSlice;
  final bool compact;
  final Widget child;

  StudioSurfaceShape get _shape {
    switch (style) {
      case GameFrameStyle.tacticalChamfer:
        return StudioSurfaceShape.chamfered;
      case GameFrameStyle.cosmicLuxury:
      case GameFrameStyle.occultArtDeco:
        return StudioSurfaceShape.ornate;
      case GameFrameStyle.y2kStreetSkew:
        return StudioSurfaceShape.skewed;
      case GameFrameStyle.retroPixelBevel:
        return StudioSurfaceShape.pixelStepped;
    }
  }

  @override
  Widget build(BuildContext context) {
    final shape = _shape;
    final double effChamfer = compact ? math.min(chamfer, 7.0) : chamfer;
    final double skew = compact ? 0.14 : 0.055;

    final Widget content = sliceImage != null && centerSlice != null
        ? CustomPaint(
            painter: _RasterNineSlicePainter(image: sliceImage!, centerSlice: centerSlice!),
            child: Padding(padding: padding, child: child),
          )
        : CustomPaint(
            painter: _ParametricNineSlicePainter(
              style: style,
              shape: shape,
              fillColor: fillColor,
              borderColor: borderColor,
              accentColor: accentColor,
              secondaryAccent: secondaryAccent ?? accentColor,
              borderWidth: borderWidth,
              chamfer: effChamfer,
              skewRatio: skew,
              highlighted: highlighted,
              compact: compact,
            ),
            child: ClipPath(
              clipper: GameContourClipper(
                shape: shape,
                chamfer: effChamfer,
                skewRatio: skew,
                pixelStep: compact ? 2.5 : 4.0,
              ),
              child: Padding(padding: padding, child: child),
            ),
          );

    return content;
  }
}

class _RasterNineSlicePainter extends CustomPainter {
  const _RasterNineSlicePainter({required this.image, required this.centerSlice});

  final ui.Image image;
  final Rect centerSlice;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    paintImage(
      canvas: canvas,
      rect: Offset.zero & size,
      image: image,
      centerSlice: centerSlice,
      fit: BoxFit.fill,
    );
  }

  @override
  bool shouldRepaint(_RasterNineSlicePainter old) =>
      old.image != image || old.centerSlice != centerSlice;
}

class _ParametricNineSlicePainter extends CustomPainter {
  const _ParametricNineSlicePainter({
    required this.style,
    required this.shape,
    required this.fillColor,
    required this.borderColor,
    required this.accentColor,
    required this.secondaryAccent,
    required this.borderWidth,
    required this.chamfer,
    required this.skewRatio,
    required this.highlighted,
    required this.compact,
  });

  final GameFrameStyle style;
  final StudioSurfaceShape shape;
  final Color fillColor;
  final Color borderColor;
  final Color accentColor;
  final Color secondaryAccent;
  final double borderWidth;
  final double chamfer;
  final double skewRatio;
  final bool highlighted;
  final bool compact;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final Path path = GameContourPath.build(
      size,
      shape,
      chamfer: chamfer,
      skewRatio: skewRatio,
      pixelStep: compact ? 2.5 : 4.0,
    );

    // Hard offset shadow for Y2K / Persona-style pop depth
    if (style == GameFrameStyle.y2kStreetSkew) {
      final double off = compact ? 2.0 : 3.5;
      canvas.save();
      canvas.translate(off, off);
      canvas.drawPath(path, Paint()..color = highlighted ? accentColor : secondaryAccent);
      canvas.restore();
    } else if (highlighted) {
      canvas.drawPath(
        path,
        Paint()
          ..color = accentColor.withValues(alpha: 0.24)
          ..maskFilter = const MaskFilter.blur(BlurStyle.outer, 8),
      );
    }

    // Subtle directional surface fill
    final fillShader = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        Color.lerp(fillColor, const Color(0xFFFFFFFF), 0.05)!,
        fillColor,
        Color.lerp(fillColor, const Color(0xFF000000), 0.06)!,
      ],
    ).createShader(Offset.zero & size);
    canvas.drawPath(path, Paint()..shader = fillShader);

    // Main outer stroke
    final Color edgeColor = highlighted ? accentColor : borderColor;
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = highlighted ? borderWidth + 0.5 : borderWidth
        ..color = edgeColor,
    );

    if (compact) return;

    // 1:1 corner-locked ornamental overlays per archetype
    switch (style) {
      case GameFrameStyle.tacticalChamfer:
        final lug = Path()
          ..moveTo(0, chamfer + 8)
          ..lineTo(0, chamfer)
          ..lineTo(chamfer, 0)
          ..lineTo(chamfer + 12, 0);
        canvas.drawPath(
          lug,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.6
            ..color = accentColor,
        );
        final tab = Path()
          ..moveTo(size.width - 26, size.height)
          ..lineTo(size.width - chamfer, size.height)
          ..lineTo(size.width, size.height - chamfer);
        canvas.drawPath(
          tab,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6
            ..color = secondaryAccent.withValues(alpha: 0.8),
        );
      case GameFrameStyle.cosmicLuxury:
        final inset = Rect.fromLTWH(4, 4, math.max(size.width - 8, 2), math.max(size.height - 8, 2));
        final innerPath = GameContourPath.build(inset.size, shape, chamfer: chamfer * 0.72);
        canvas.save();
        canvas.translate(4, 4);
        canvas.drawPath(
          innerPath,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.8
            ..color = accentColor.withValues(alpha: highlighted ? 0.72 : 0.34),
        );
        canvas.restore();
        _drawDiamond(canvas, Offset(size.width * 0.5, 0), 3.6, accentColor);
        _drawDiamond(canvas, Offset(size.width * 0.5, size.height), 3.0, secondaryAccent);
      case GameFrameStyle.y2kStreetSkew:
        canvas.drawLine(
          Offset(12, 0),
          Offset(math.min(size.width * 0.35, 72), 0),
          Paint()
            ..strokeWidth = 3.0
            ..color = accentColor,
        );
      case GameFrameStyle.occultArtDeco:
        final inset = Rect.fromLTWH(5, 5, math.max(size.width - 10, 2), math.max(size.height - 10, 2));
        canvas.drawRect(
          inset,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.9
            ..color = secondaryAccent.withValues(alpha: 0.65),
        );
        _drawDiamond(canvas, const Offset(9, 9), 3.2, accentColor);
        _drawDiamond(canvas, Offset(size.width - 9, 9), 3.2, accentColor);
        _drawDiamond(canvas, Offset(9, size.height - 9), 3.2, accentColor);
        _drawDiamond(canvas, Offset(size.width - 9, size.height - 9), 3.2, accentColor);
      case GameFrameStyle.retroPixelBevel:
        canvas.drawLine(
          Offset(8, 3),
          Offset(size.width - 8, 3),
          Paint()
            ..strokeWidth = 1.6
            ..color = const Color(0x40FFFFFF),
        );
        canvas.drawLine(
          Offset(8, size.height - 3),
          Offset(size.width - 8, size.height - 3),
          Paint()
            ..strokeWidth = 1.6
            ..color = const Color(0x55000000),
        );
    }
  }

  void _drawDiamond(Canvas canvas, Offset center, double r, Color color) {
    final d = Path()
      ..moveTo(center.dx, center.dy - r)
      ..lineTo(center.dx + r, center.dy)
      ..lineTo(center.dx, center.dy + r)
      ..lineTo(center.dx - r, center.dy)
      ..close();
    canvas.drawPath(d, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_ParametricNineSlicePainter old) =>
      old.style != style ||
      old.fillColor != fillColor ||
      old.borderColor != borderColor ||
      old.accentColor != accentColor ||
      old.secondaryAccent != secondaryAccent ||
      old.highlighted != highlighted ||
      old.borderWidth != borderWidth ||
      old.compact != compact;
}
