import 'dart:math' as math;
import 'package:flutter/widgets.dart';

import 'kernel_mask.dart';
import 'kernel_material_bridge.dart';
import 'studio_skin.dart';

/// Maps a [KernelMaskShapeKind] to the closest abstract [StudioSurfaceShape] skin hint.
StudioSurfaceShape mapMaskShapeToStudioSurfaceShape(KernelMaskShapeKind shape) =>
    switch (shape) {
      KernelMaskShapeKind.bevel ||
      KernelMaskShapeKind.asymmetricChamfer ||
      KernelMaskShapeKind.notch =>
        StudioSurfaceShape.chamfered,
      KernelMaskShapeKind.skewed => StudioSurfaceShape.skewed,
      KernelMaskShapeKind.steppedPixel => StudioSurfaceShape.pixelStepped,
      KernelMaskShapeKind.steppedDeco ||
      KernelMaskShapeKind.scallopStamp ||
      KernelMaskShapeKind.organicDeckle =>
        StudioSurfaceShape.ornate,
      _ => StudioSurfaceShape.rounded,
    };

/// Builds a deterministic Flutter vector [Path] for any [IMask] contour shape.
Path buildKernelMaskPath(
  Size size,
  IMask mask, {
  Path Function(Size size)? customPathBuilder,
}) {
  if (size.width <= 0 || size.height <= 0) return Path();
  final w = size.width;
  final h = size.height;
  final maxR = math.min(w, h) * 0.5;
  final r = mask.radius.clamp(0.0, maxR).toDouble();

  Path inner;
  switch (mask.shape) {
    case KernelMaskShapeKind.sharp:
      inner = Path()..addRect(Offset.zero & size);

    case KernelMaskShapeKind.round:
      inner = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(r)));

    case KernelMaskShapeKind.pill:
      inner = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(maxR)));

    case KernelMaskShapeKind.circle:
      final diameter = math.min(w, h);
      final circleRect = Rect.fromCenter(
        center: Offset(w / 2, h / 2),
        width: diameter,
        height: diameter,
      );
      inner = Path()..addOval(circleRect);

    case KernelMaskShapeKind.squircle:
      inner = ContinuousRectangleBorder(
        borderRadius: BorderRadius.circular(r),
      ).getOuterPath(Offset.zero & size);

    case KernelMaskShapeKind.bevel:
      final c = math.min(r > 0 ? r : 10.0, math.min(w, h) * 0.35);
      inner = Path()
        ..moveTo(c, 0)
        ..lineTo(w - c, 0)
        ..lineTo(w, c)
        ..lineTo(w, h - c)
        ..lineTo(w - c, h)
        ..lineTo(c, h)
        ..lineTo(0, h - c)
        ..lineTo(0, c)
        ..close();

    case KernelMaskShapeKind.asymmetricChamfer:
      final c = math.min(r > 0 ? r : 11.0, math.min(w, h) * 0.28);
      inner = Path()
        ..moveTo(c, 0)
        ..lineTo(w - c * 0.45, 0)
        ..lineTo(w, c * 0.45)
        ..lineTo(w, h - c)
        ..lineTo(w - c, h)
        ..lineTo(c * 0.45, h)
        ..lineTo(0, h - c * 0.45)
        ..lineTo(0, c)
        ..close();

    case KernelMaskShapeKind.skewed:
      final dx = math.min(h * mask.skewRatio, w * 0.25);
      inner = Path()
        ..moveTo(dx, 0)
        ..lineTo(w, 0)
        ..lineTo(w - dx, h)
        ..lineTo(0, h)
        ..close();

    case KernelMaskShapeKind.scoop:
      final c = math.min(r > 0 ? r : 12.0, math.min(w, h) * 0.32);
      inner = Path()
        ..moveTo(c, 0)
        ..lineTo(w - c, 0)
        ..arcToPoint(Offset(w, c), radius: Radius.circular(c), clockwise: false)
        ..lineTo(w, h - c)
        ..arcToPoint(Offset(w - c, h), radius: Radius.circular(c), clockwise: false)
        ..lineTo(c, h)
        ..arcToPoint(Offset(0, h - c), radius: Radius.circular(c), clockwise: false)
        ..lineTo(0, c)
        ..arcToPoint(Offset(c, 0), radius: Radius.circular(c), clockwise: false)
        ..close();

    case KernelMaskShapeKind.notch:
      final c = math.min(r > 0 ? r : 10.0, math.min(w, h) * 0.3);
      inner = Path()
        ..moveTo(c, 0)
        ..lineTo(w - c, 0)
        ..lineTo(w - c, c)
        ..lineTo(w, c)
        ..lineTo(w, h - c)
        ..lineTo(w - c, h - c)
        ..lineTo(w - c, h)
        ..lineTo(c, h)
        ..lineTo(c, h - c)
        ..lineTo(0, h - c)
        ..lineTo(0, c)
        ..lineTo(c, c)
        ..close();

    case KernelMaskShapeKind.steppedDeco:
      final n = math.min(r > 0 ? r : 10.0, math.min(w, h) * 0.25);
      final k = n * 0.42;
      inner = Path()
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

    case KernelMaskShapeKind.steppedPixel:
      final s = math.min(mask.stepSize, math.min(w, h) * 0.16);
      inner = Path()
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

    case KernelMaskShapeKind.scallopStamp:
      final pitch = math.max(6.0, mask.stepSize * 2.5);
      final sr = pitch * 0.35;
      inner = Path()..moveTo(0, 0);
      final topSteps = math.max(1, (w / pitch).floor());
      final segW = w / topSteps;
      for (var i = 0; i < topSteps; i += 1) {
        final nextX = (i + 1) * segW;
        inner.quadraticBezierTo(i * segW + segW / 2, sr, nextX, 0);
      }
      final sideSteps = math.max(1, (h / pitch).floor());
      final segH = h / sideSteps;
      for (var i = 0; i < sideSteps; i += 1) {
        final nextY = (i + 1) * segH;
        inner.quadraticBezierTo(w - sr, i * segH + segH / 2, w, nextY);
      }
      for (var i = topSteps - 1; i >= 0; i -= 1) {
        final nextX = i * segW;
        inner.quadraticBezierTo(i * segW + segW / 2, h - sr, nextX, h);
      }
      for (var i = sideSteps - 1; i >= 0; i -= 1) {
        final nextY = i * segH;
        inner.quadraticBezierTo(sr, i * segH + segH / 2, 0, nextY);
      }
      inner.close();

    case KernelMaskShapeKind.organicDeckle:
      final amp = math.min(mask.stepSize * 0.6, math.min(w, h) * 0.08);
      inner = Path()
        ..moveTo(amp, amp)
        ..quadraticBezierTo(w * 0.25, 0, w * 0.5, amp * 0.8)
        ..quadraticBezierTo(w * 0.75, amp * 1.4, w - amp, amp)
        ..quadraticBezierTo(w, h * 0.3, w - amp * 0.7, h * 0.6)
        ..quadraticBezierTo(w, h * 0.85, w - amp, h - amp)
        ..quadraticBezierTo(w * 0.7, h, w * 0.45, h - amp * 0.7)
        ..quadraticBezierTo(w * 0.2, h, amp, h - amp)
        ..quadraticBezierTo(0, h * 0.65, amp * 0.8, h * 0.35)
        ..close();

    case KernelMaskShapeKind.customPath:
      inner = customPathBuilder != null
          ? customPathBuilder(size)
          : (Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(r))));
  }

  if (!mask.inverted) return inner;
  return Path()
    ..fillType = PathFillType.evenOdd
    ..addRect(Offset.zero & size)
    ..addPath(inner, Offset.zero);
}

/// Clips a widget tree to an [IMask]'s contour path.
class KernelMaskClipper extends CustomClipper<Path> {
  const KernelMaskClipper({
    required this.mask,
    this.customPathBuilder,
  });

  final IMask mask;
  final Path Function(Size size)? customPathBuilder;

  @override
  Path getClip(Size size) => buildKernelMaskPath(
        size,
        mask,
        customPathBuilder: customPathBuilder,
      );

  @override
  bool shouldReclip(covariant KernelMaskClipper oldClipper) => true;
}

/// Paints an [IMask]'s border topology (`closed`, `doubleHairline`, `brackets`, `singleEdge`, `lost`).
class KernelMaskBorderPainter extends CustomPainter {
  const KernelMaskBorderPainter({
    required this.mask,
    required this.borderColor,
    this.borderWidthOverride,
    this.customPathBuilder,
  });

  final IMask mask;
  final Color borderColor;
  final double? borderWidthOverride;
  final Path Function(Size size)? customPathBuilder;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final effectiveWidth = borderWidthOverride ?? mask.borderWidth;
    if (mask.topology == KernelMaskBorderTopology.lost || effectiveWidth <= 0) return;

    final paint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = effectiveWidth
      ..strokeCap = StrokeCap.square;

    switch (mask.topology) {
      case KernelMaskBorderTopology.lost:
        return;

      case KernelMaskBorderTopology.closed:
        final path = buildKernelMaskPath(
          size,
          mask,
          customPathBuilder: customPathBuilder,
        );
        canvas.drawPath(path, paint);

      case KernelMaskBorderTopology.doubleHairline:
        final outer = buildKernelMaskPath(
          size,
          mask,
          customPathBuilder: customPathBuilder,
        );
        canvas.drawPath(outer, paint);
        final inset = effectiveWidth * 2.5;
        if (size.width > inset * 2 && size.height > inset * 2) {
          canvas.save();
          canvas.translate(inset, inset);
          final innerSize = Size(size.width - inset * 2, size.height - inset * 2);
          final inner = buildKernelMaskPath(
            innerSize,
            mask,
            customPathBuilder: customPathBuilder,
          );
          canvas.drawPath(inner, paint);
          canvas.restore();
        }

      case KernelMaskBorderTopology.brackets:
        final len = math.min(math.max(8.0, mask.radius), math.min(size.width, size.height) * 0.35);
        final w = size.width;
        final h = size.height;
        final brackets = Path()
          ..moveTo(0, len)
          ..lineTo(0, 0)
          ..lineTo(len, 0)
          ..moveTo(w - len, 0)
          ..lineTo(w, 0)
          ..lineTo(w, len)
          ..moveTo(w, h - len)
          ..lineTo(w, h)
          ..lineTo(w - len, h)
          ..moveTo(len, h)
          ..lineTo(0, h)
          ..lineTo(0, h - len);
        canvas.drawPath(brackets, paint);

      case KernelMaskBorderTopology.singleEdge:
        canvas.drawLine(Offset.zero, Offset(0, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(covariant KernelMaskBorderPainter oldDelegate) => true;
}

/// Applies an [IMask] contour clip and border topology around any Flutter child widget.
class KernelMaskBridge extends StatelessWidget {
  const KernelMaskBridge({
    super.key,
    required this.mask,
    required this.child,
    this.borderColor,
    this.customPathBuilder,
  });

  final IMask mask;
  final Widget child;
  final Color? borderColor;
  final Path Function(Size size)? customPathBuilder;

  @override
  Widget build(BuildContext context) {
    if (!mask.enabled) return child;

    var current = child;
    if (mask.clipBehavior != KernelMaskClipBehavior.none) {
      final clip = mask.clipBehavior == KernelMaskClipBehavior.hardEdge
          ? Clip.hardEdge
          : Clip.antiAlias;
      current = ClipPath(
        clipBehavior: clip,
        clipper: KernelMaskClipper(
          mask: mask,
          customPathBuilder: customPathBuilder,
        ),
        child: current,
      );
    }

    final matProps = KernelMaterialScope.maybeOf(context)?.material.properties;
    final effectiveBorderWidth = matProps?.borderWidth ?? mask.borderWidth;
    if (mask.topology != KernelMaskBorderTopology.lost && effectiveBorderWidth > 0) {
      final palette = StudioSkinScope.of(context).palette;
      final resolvedColor = borderColor ??
          resolveKernelMaterialColor(matProps?.borderColorToken, palette) ??
          palette.border;
      current = CustomPaint(
        foregroundPainter: KernelMaskBorderPainter(
          mask: mask,
          borderColor: resolvedColor,
          borderWidthOverride: effectiveBorderWidth,
          customPathBuilder: customPathBuilder,
        ),
        child: current,
      );
    }

    return current;
  }
}
