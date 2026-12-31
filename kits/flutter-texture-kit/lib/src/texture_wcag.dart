import 'dart:math' as math;
import 'package:flutter/widgets.dart';

double _channelLinear(double srgb) {
  return srgb <= 0.03928
      ? srgb / 12.92
      : math.pow((srgb + 0.055) / 1.055, 2.4).toDouble();
}

/// Computes W3C WCAG 2.x relative luminance (`0.0..1.0`).
double relativeLuminance(Color c) {
  return 0.2126 * _channelLinear(c.r) +
      0.7152 * _channelLinear(c.g) +
      0.0722 * _channelLinear(c.b);
}

/// Computes exact W3C WCAG contrast ratio (`1.0..21.0`).
double computeWcagContrast(Color fg, Color bg) {
  final double l1 = relativeLuminance(fg);
  final double l2 = relativeLuminance(bg);
  final double lighter = math.max(l1, l2);
  final double darker = math.min(l1, l2);
  return (lighter + 0.05) / (darker + 0.05);
}

/// Evaluates worst-case contrast ratio against both `+delta` bright peaks and
/// `-delta` dark valleys of a subtle neutral-gray background texture.
double computeWorstCaseWcagContrast(
  Color fg,
  Color baseBg,
  double luminanceDelta,
) {
  Color shift(double offset) {
    return Color.fromARGB(
      255,
      ((baseBg.r + offset).clamp(0.0, 1.0) * 255.0).round(),
      ((baseBg.g + offset).clamp(0.0, 1.0) * 255.0).round(),
      ((baseBg.b + offset).clamp(0.0, 1.0) * 255.0).round(),
    );
  }

  final double peakRatio = computeWcagContrast(fg, shift(luminanceDelta));
  final double valleyRatio = computeWcagContrast(fg, shift(-luminanceDelta));
  return math.min(peakRatio, valleyRatio);
}
