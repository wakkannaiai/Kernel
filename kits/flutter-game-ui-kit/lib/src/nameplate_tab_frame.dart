import 'dart:math' as math;
import 'package:flutter/widgets.dart';
import 'package:flutter_shader_kit/flutter_shader_kit.dart';

/// Italicized parallelogram nameplate / tab container inspired by *Blue Archive*,
/// *Persona 5*, *Zenless Zone Zero*, and classic ADV speaker plates.
///
/// By default [keepChildUpright] stays `true` so names and subtitles remain
/// crisp and horizontal while the enclosing frame conveys kinetic 11-15° slant.
class NameplateTabFrame extends StatelessWidget {
  const NameplateTabFrame({
    super.key,
    required this.child,
    required this.fillColor,
    required this.borderColor,
    this.accentStripeColor,
    this.slantDegrees = 12.0,
    this.cornerRadius = 3.0,
    this.borderWidth = 1.4,
    this.doubleHairline = false,
    this.keepChildUpright = true,
    this.padding = const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
    this.leadingAccentWidth = 4.0,
    this.shadowColor,
    this.shadowOffset = const Offset(3, 3),
  });

  final Widget child;
  final Color fillColor;
  final Color borderColor;
  final Color? accentStripeColor;
  final double slantDegrees;
  final double cornerRadius;
  final double borderWidth;
  final bool doubleHairline;
  final bool keepChildUpright;
  final EdgeInsetsGeometry padding;
  final double leadingAccentWidth;
  final Color? shadowColor;
  final Offset shadowOffset;

  @override
  Widget build(BuildContext context) {
    final double clampedDeg = slantDegrees.clamp(-35.0, 35.0);
    final double slantRad = clampedDeg * math.pi / 180.0;
    final SkewParallelogramBorder shape = SkewParallelogramBorder(
      slantDegrees: clampedDeg,
      cornerRadius: cornerRadius,
      doubleHairline: doubleHairline,
      side: BorderSide(color: borderColor, width: borderWidth),
    );

    final Widget innerChild = keepChildUpright
        ? child
        : Transform(
            alignment: Alignment.center,
            transform: Matrix4.skewX(-slantRad),
            child: child,
          );

    final Widget plate = ClipPath(
      clipper: ShapeBorderClipper(shape: shape),
      child: DecoratedBox(
        decoration: ShapeDecoration(color: fillColor, shape: shape),
        child: Stack(
          alignment: Alignment.centerLeft,
          children: [
            if (accentStripeColor != null && leadingAccentWidth > 0)
              Positioned(
                top: 0,
                bottom: 0,
                left: 0,
                width: leadingAccentWidth + 10.0,
                child: Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.skewX(-slantRad),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      width: leadingAccentWidth,
                      color: accentStripeColor,
                    ),
                  ),
                ),
              ),
            Padding(
              padding: padding,
              child: innerChild,
            ),
          ],
        ),
      ),
    );

    if (shadowColor == null || shadowOffset == Offset.zero) {
      return plate;
    }

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: Transform.translate(
            offset: shadowOffset,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: ShapeDecoration(
                  color: shadowColor,
                  shape: SkewParallelogramBorder(
                    slantDegrees: clampedDeg,
                    cornerRadius: cornerRadius,
                    side: BorderSide.none,
                  ),
                ),
              ),
            ),
          ),
        ),
        plate,
      ],
    );
  }
}
