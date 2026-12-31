import 'dart:math' as math;
import 'package:flutter/widgets.dart';
import 'package:flutter_fluent_studio_kit/flutter_fluent_studio_kit.dart';

/// Builds crisp non-rectangular vector paths (chamfered, skewed, pixel-stepped,
/// ornate Art-Deco) without locking UI skins to `BorderRadius`.
class GameContourPath {
  const GameContourPath._();

  static Path build(
    Size size,
    StudioSurfaceShape shape, {
    double chamfer = 11.0,
    double skewRatio = 0.08,
    double pixelStep = 4.0,
    double radius = 8.0,
  }) {
    final double w = size.width;
    final double h = size.height;
    final double c = math.min(chamfer, math.min(w, h) * 0.28);

    switch (shape) {
      case StudioSurfaceShape.rounded:
        return Path()
          ..addRRect(RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)));

      case StudioSurfaceShape.chamfered:
        return Path()
          ..moveTo(c, 0)
          ..lineTo(w - c * 0.45, 0)
          ..lineTo(w, c * 0.45)
          ..lineTo(w, h - c)
          ..lineTo(w - c, h)
          ..lineTo(c * 0.45, h)
          ..lineTo(0, h - c * 0.45)
          ..lineTo(0, c)
          ..close();

      case StudioSurfaceShape.skewed:
        final double dx = math.min(h * skewRatio, 12.0);
        return Path()
          ..moveTo(dx, 0)
          ..lineTo(w, 0)
          ..lineTo(w - dx, h)
          ..lineTo(0, h)
          ..close();

      case StudioSurfaceShape.pixelStepped:
        final double s = math.min(pixelStep, math.min(w, h) * 0.16);
        return Path()
          ..moveTo(s * 2, 0)
          ..lineTo(w - s * 2, 0)
          ..lineTo(w - s * 2, s)
          ..lineTo(w - s, s)
          ..lineTo(w - s, s * 2)
          ..lineTo(w, s * 2)
          ..lineTo(w, h - s * 2)
          ..lineTo(w - s, h - s * 2)
          ..lineTo(w - s, h - s)
          ..lineTo(w - s * 2, h - s)
          ..lineTo(w - s * 2, h)
          ..lineTo(s * 2, h)
          ..lineTo(s * 2, h - s)
          ..lineTo(s, h - s)
          ..lineTo(s, h - s * 2)
          ..lineTo(0, h - s * 2)
          ..lineTo(0, s * 2)
          ..lineTo(s, s * 2)
          ..lineTo(s, s)
          ..lineTo(s * 2, s)
          ..close();

      case StudioSurfaceShape.ornate:
        final double n = math.min(c * 0.9, 10.0);
        final double k = n * 0.42;
        return Path()
          ..moveTo(n, 0)
          ..lineTo(w - n, 0)
          ..lineTo(w - k, k)
          ..lineTo(w, n)
          ..lineTo(w, h - n)
          ..lineTo(w - k, h - k)
          ..lineTo(w - n, h)
          ..lineTo(n, h)
          ..lineTo(k, h - k)
          ..lineTo(0, h - n)
          ..lineTo(0, n)
          ..lineTo(k, k)
          ..close();
    }
  }
}

class GameContourClipper extends CustomClipper<Path> {
  const GameContourClipper({
    required this.shape,
    this.chamfer = 10.0,
    this.skewRatio = 0.08,
    this.pixelStep = 4.0,
    this.radius = 8.0,
  });

  final StudioSurfaceShape shape;
  final double chamfer;
  final double skewRatio;
  final double pixelStep;
  final double radius;

  @override
  Path getClip(Size size) => GameContourPath.build(
        size,
        shape,
        chamfer: chamfer,
        skewRatio: skewRatio,
        pixelStep: pixelStep,
        radius: radius,
      );

  @override
  bool shouldReclip(GameContourClipper old) =>
      old.shape != shape ||
      old.chamfer != chamfer ||
      old.skewRatio != skewRatio ||
      old.pixelStep != pixelStep ||
      old.radius != radius;
}
