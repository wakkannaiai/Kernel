import 'dart:math' as math;
import 'package:flutter/widgets.dart';

/// Computes the optically balanced inner radius inside a nested container:
/// `R_inner = max(0, R_outer - padding - opticalOffset)`.
double concentricRadius(
  double outerRadius,
  double padding, {
  double opticalOffset = 0.0,
}) {
  return math.max(0.0, outerRadius - padding - opticalOffset);
}

/// Concave quarter-circle corner border echoing traditional Chinese *weijiao*
/// framing, classical plaques, and W3C CSS `corner-shape: scoop`.
class ScoopRectangleBorder extends OutlinedBorder {
  const ScoopRectangleBorder({
    this.radius = 14.0,
    super.side,
  });

  final double radius;

  Path _buildPath(Rect rect) {
    final double r = math.min(
      radius.clamp(0.0, double.infinity),
      math.min(rect.width, rect.height) * 0.5,
    );
    if (r <= 0.0) return Path()..addRect(rect);
    return Path()
      ..moveTo(rect.left + r, rect.top)
      ..lineTo(rect.right - r, rect.top)
      ..arcToPoint(
        Offset(rect.right, rect.top + r),
        radius: Radius.circular(r),
        clockwise: false,
      )
      ..lineTo(rect.right, rect.bottom - r)
      ..arcToPoint(
        Offset(rect.right - r, rect.bottom),
        radius: Radius.circular(r),
        clockwise: false,
      )
      ..lineTo(rect.left + r, rect.bottom)
      ..arcToPoint(
        Offset(rect.left, rect.bottom - r),
        radius: Radius.circular(r),
        clockwise: false,
      )
      ..lineTo(rect.left, rect.top + r)
      ..arcToPoint(
        Offset(rect.left + r, rect.top),
        radius: Radius.circular(r),
        clockwise: false,
      )
      ..close();
  }

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      _buildPath(rect.deflate(side.strokeInset));

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      _buildPath(rect.inflate(side.strokeOutset));

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side.style == BorderStyle.none || side.width <= 0) return;
    final Paint paint = side.toPaint();
    canvas.drawPath(_buildPath(rect.inflate(side.strokeOffset * 0.5)), paint);
  }

  @override
  ScoopRectangleBorder copyWith({BorderSide? side, double? radius}) =>
      ScoopRectangleBorder(side: side ?? this.side, radius: radius ?? this.radius);

  @override
  ShapeBorder scale(double t) =>
      ScoopRectangleBorder(side: side.scale(t), radius: radius * t);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ScoopRectangleBorder &&
          other.side == side &&
          other.radius == radius);

  @override
  int get hashCode => Object.hash(side, radius);
}

/// Sharp 90-degree concave corner notch border matching ticket stubs, cartridge
/// slots, and W3C CSS `corner-shape: notch`.
class NotchRectangleBorder extends OutlinedBorder {
  const NotchRectangleBorder({
    this.notchSize = 10.0,
    super.side,
  });

  final double notchSize;

  Path _buildPath(Rect rect) {
    final double n = math.min(
      notchSize.clamp(0.0, double.infinity),
      math.min(rect.width, rect.height) * 0.5,
    );
    if (n <= 0.0) return Path()..addRect(rect);
    return Path()
      ..moveTo(rect.left + n, rect.top)
      ..lineTo(rect.right - n, rect.top)
      ..lineTo(rect.right - n, rect.top + n)
      ..lineTo(rect.right, rect.top + n)
      ..lineTo(rect.right, rect.bottom - n)
      ..lineTo(rect.right - n, rect.bottom - n)
      ..lineTo(rect.right - n, rect.bottom)
      ..lineTo(rect.left + n, rect.bottom)
      ..lineTo(rect.left + n, rect.bottom - n)
      ..lineTo(rect.left, rect.bottom - n)
      ..lineTo(rect.left, rect.top + n)
      ..lineTo(rect.left + n, rect.top + n)
      ..close();
  }

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      _buildPath(rect.deflate(side.strokeInset));

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      _buildPath(rect.inflate(side.strokeOutset));

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side.style == BorderStyle.none || side.width <= 0) return;
    canvas.drawPath(_buildPath(rect.inflate(side.strokeOffset * 0.5)), side.toPaint());
  }

  @override
  NotchRectangleBorder copyWith({BorderSide? side, double? notchSize}) =>
      NotchRectangleBorder(
        side: side ?? this.side,
        notchSize: notchSize ?? this.notchSize,
      );

  @override
  ShapeBorder scale(double t) =>
      NotchRectangleBorder(side: side.scale(t), notchSize: notchSize * t);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is NotchRectangleBorder &&
          other.side == side &&
          other.notchSize == notchSize);

  @override
  int get hashCode => Object.hash(side, notchSize);
}

/// Multi-tier stepped corner border inspired by 1920s Art Deco plaques and
/// horology display bezels.
class SteppedDecoBorder extends OutlinedBorder {
  const SteppedDecoBorder({
    this.stepSize = 6.0,
    this.steps = 2,
    super.side,
  });

  final double stepSize;
  final int steps;

  Path _buildPath(Rect rect) {
    final int count = steps.clamp(1, 4);
    final double maxS = math.min(rect.width, rect.height) * 0.45 / count;
    final double s = math.min(stepSize.clamp(0.0, double.infinity), maxS);
    if (s <= 0.0) return Path()..addRect(rect);

    final Path path = Path();
    path.moveTo(rect.left + s * count, rect.top);
    path.lineTo(rect.right - s * count, rect.top);
    // Top-right descending steps
    for (int i = 0; i < count; i += 1) {
      final double x = rect.right - s * (count - i - 1);
      final double y = rect.top + s * (i + 1);
      path.lineTo(rect.right - s * (count - i), y);
      path.lineTo(x, y);
    }
    path.lineTo(rect.right, rect.bottom - s * count);
    // Bottom-right descending steps
    for (int i = 0; i < count; i += 1) {
      final double x = rect.right - s * (i + 1);
      final double y = rect.bottom - s * (count - i);
      path.lineTo(x, y);
      path.lineTo(x, rect.bottom - s * (count - i - 1));
    }
    path.lineTo(rect.left + s * count, rect.bottom);
    // Bottom-left ascending steps
    for (int i = 0; i < count; i += 1) {
      final double x = rect.left + s * (count - i - 1);
      final double y = rect.bottom - s * (i + 1);
      path.lineTo(rect.left + s * (count - i), y);
      path.lineTo(x, y);
    }
    path.lineTo(rect.left, rect.top + s * count);
    // Top-left ascending steps
    for (int i = 0; i < count; i += 1) {
      final double x = rect.left + s * (i + 1);
      final double y = rect.top + s * (count - i);
      path.lineTo(x, y);
      path.lineTo(x, rect.top + s * (count - i - 1));
    }
    return path..close();
  }

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      _buildPath(rect.deflate(side.strokeInset));

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      _buildPath(rect.inflate(side.strokeOutset));

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side.style == BorderStyle.none || side.width <= 0) return;
    canvas.drawPath(_buildPath(rect.inflate(side.strokeOffset * 0.5)), side.toPaint());
  }

  @override
  SteppedDecoBorder copyWith({BorderSide? side, double? stepSize, int? steps}) =>
      SteppedDecoBorder(
        side: side ?? this.side,
        stepSize: stepSize ?? this.stepSize,
        steps: steps ?? this.steps,
      );

  @override
  ShapeBorder scale(double t) => SteppedDecoBorder(
        side: side.scale(t),
        stepSize: stepSize * t,
        steps: steps,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SteppedDecoBorder &&
          other.side == side &&
          other.stepSize == stepSize &&
          other.steps == steps);

  @override
  int get hashCode => Object.hash(side, stepSize, steps);
}

/// Asymmetric / diagonal chamfered border tailored to tactical HUDs and
/// industrial telemetry cards.
class AsymmetricChamferBorder extends OutlinedBorder {
  const AsymmetricChamferBorder({
    this.topLeft = 0.0,
    this.topRight = 16.0,
    this.bottomRight = 0.0,
    this.bottomLeft = 16.0,
    super.side,
  });

  final double topLeft;
  final double topRight;
  final double bottomRight;
  final double bottomLeft;

  Path _buildPath(Rect rect) {
    final double cap = math.min(rect.width, rect.height) * 0.5;
    final double tl = topLeft.clamp(0.0, cap);
    final double tr = topRight.clamp(0.0, cap);
    final double br = bottomRight.clamp(0.0, cap);
    final double bl = bottomLeft.clamp(0.0, cap);
    return Path()
      ..moveTo(rect.left + tl, rect.top)
      ..lineTo(rect.right - tr, rect.top)
      ..lineTo(rect.right, rect.top + tr)
      ..lineTo(rect.right, rect.bottom - br)
      ..lineTo(rect.right - br, rect.bottom)
      ..lineTo(rect.left + bl, rect.bottom)
      ..lineTo(rect.left, rect.bottom - bl)
      ..lineTo(rect.left, rect.top + tl)
      ..close();
  }

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      _buildPath(rect.deflate(side.strokeInset));

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      _buildPath(rect.inflate(side.strokeOutset));

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side.style == BorderStyle.none || side.width <= 0) return;
    canvas.drawPath(_buildPath(rect.inflate(side.strokeOffset * 0.5)), side.toPaint());
  }

  @override
  AsymmetricChamferBorder copyWith({
    BorderSide? side,
    double? topLeft,
    double? topRight,
    double? bottomRight,
    double? bottomLeft,
  }) =>
      AsymmetricChamferBorder(
        side: side ?? this.side,
        topLeft: topLeft ?? this.topLeft,
        topRight: topRight ?? this.topRight,
        bottomRight: bottomRight ?? this.bottomRight,
        bottomLeft: bottomLeft ?? this.bottomLeft,
      );

  @override
  ShapeBorder scale(double t) => AsymmetricChamferBorder(
        side: side.scale(t),
        topLeft: topLeft * t,
        topRight: topRight * t,
        bottomRight: bottomRight * t,
        bottomLeft: bottomLeft * t,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AsymmetricChamferBorder &&
          other.side == side &&
          other.topLeft == topLeft &&
          other.topRight == topRight &&
          other.bottomRight == bottomRight &&
          other.bottomLeft == bottomLeft);

  @override
  int get hashCode => Object.hash(side, topLeft, topRight, bottomRight, bottomLeft);
}

/// Italicized parallelogram border with optional corner rounding and inner
/// double-hairline accent stroke for kinetic gacha HUDs and ADV nameplates.
class SkewParallelogramBorder extends OutlinedBorder {
  const SkewParallelogramBorder({
    this.slantDegrees = 12.0,
    this.cornerRadius = 0.0,
    this.doubleHairline = false,
    this.hairlineInset = 3.5,
    this.hairlineColor,
    super.side,
  });

  final double slantDegrees;
  final double cornerRadius;
  final bool doubleHairline;
  final double hairlineInset;
  final Color? hairlineColor;

  Path _buildPath(Rect rect) {
    final double clampedDeg = slantDegrees.clamp(-35.0, 35.0);
    final double slantRad = clampedDeg * math.pi / 180.0;
    final double dx = math.min(
      rect.height * math.tan(slantRad).abs(),
      rect.width * 0.42,
    );

    final List<Offset> pts = clampedDeg >= 0
        ? [
            Offset(rect.left + dx, rect.top),
            Offset(rect.right, rect.top),
            Offset(rect.right - dx, rect.bottom),
            Offset(rect.left, rect.bottom),
          ]
        : [
            Offset(rect.left, rect.top),
            Offset(rect.right - dx, rect.top),
            Offset(rect.right, rect.bottom),
            Offset(rect.left + dx, rect.bottom),
          ];

    if (cornerRadius <= 0.0) {
      return Path()
        ..moveTo(pts[0].dx, pts[0].dy)
        ..lineTo(pts[1].dx, pts[1].dy)
        ..lineTo(pts[2].dx, pts[2].dy)
        ..lineTo(pts[3].dx, pts[3].dy)
        ..close();
    }

    double minEdge = double.infinity;
    for (int i = 0; i < 4; i += 1) {
      final double len = (pts[(i + 1) % 4] - pts[i]).distance;
      if (len < minEdge) minEdge = len;
    }
    final double r = math.min(cornerRadius, minEdge * 0.35);
    if (r <= 0.0) {
      return Path()
        ..moveTo(pts[0].dx, pts[0].dy)
        ..lineTo(pts[1].dx, pts[1].dy)
        ..lineTo(pts[2].dx, pts[2].dy)
        ..lineTo(pts[3].dx, pts[3].dy)
        ..close();
    }

    final Path path = Path();
    for (int i = 0; i < 4; i += 1) {
      final Offset prev = pts[(i + 3) % 4];
      final Offset curr = pts[i];
      final Offset next = pts[(i + 1) % 4];
      final Offset toPrev = prev - curr;
      final Offset toNext = next - curr;
      final Offset start = curr + toPrev * (r / toPrev.distance);
      final Offset end = curr + toNext * (r / toNext.distance);
      if (i == 0) {
        path.moveTo(start.dx, start.dy);
      } else {
        path.lineTo(start.dx, start.dy);
      }
      path.quadraticBezierTo(curr.dx, curr.dy, end.dx, end.dy);
    }
    return path..close();
  }

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      _buildPath(rect.deflate(side.strokeInset));

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      _buildPath(rect.inflate(side.strokeOutset));

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side.style == BorderStyle.none || side.width <= 0) return;
    canvas.drawPath(
      _buildPath(rect.inflate(side.strokeOffset * 0.5)),
      side.toPaint(),
    );
    if (doubleHairline &&
        rect.width > hairlineInset * 2.5 &&
        rect.height > hairlineInset * 2.5) {
      final Paint innerPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.75, side.width * 0.55)
        ..color = hairlineColor ?? side.color.withValues(alpha: 0.45);
      canvas.drawPath(_buildPath(rect.deflate(hairlineInset)), innerPaint);
    }
  }

  @override
  SkewParallelogramBorder copyWith({
    BorderSide? side,
    double? slantDegrees,
    double? cornerRadius,
    bool? doubleHairline,
    double? hairlineInset,
    Color? hairlineColor,
  }) =>
      SkewParallelogramBorder(
        side: side ?? this.side,
        slantDegrees: slantDegrees ?? this.slantDegrees,
        cornerRadius: cornerRadius ?? this.cornerRadius,
        doubleHairline: doubleHairline ?? this.doubleHairline,
        hairlineInset: hairlineInset ?? this.hairlineInset,
        hairlineColor: hairlineColor ?? this.hairlineColor,
      );

  @override
  ShapeBorder scale(double t) => SkewParallelogramBorder(
        side: side.scale(t),
        slantDegrees: slantDegrees,
        cornerRadius: cornerRadius * t,
        doubleHairline: doubleHairline,
        hairlineInset: hairlineInset * t,
        hairlineColor: hairlineColor,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SkewParallelogramBorder &&
          other.side == side &&
          other.slantDegrees == slantDegrees &&
          other.cornerRadius == cornerRadius &&
          other.doubleHairline == doubleHairline &&
          other.hairlineInset == hairlineInset &&
          other.hairlineColor == hairlineColor);

  @override
  int get hashCode => Object.hash(
        side,
        slantDegrees,
        cornerRadius,
        doubleHairline,
        hairlineInset,
        hairlineColor,
      );
}
