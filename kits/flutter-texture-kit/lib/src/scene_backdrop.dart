import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import 'texture_wcag.dart';

/// Rendering engine for the atmospheric scene backdrop layer.
enum SceneBackdropKind { none, preset, image }

/// Built-in procedural ambient scene presets harmonized to the active OKLCH palette.
enum SceneBackdropPreset {
  starfield,
  auroraMist,
  galleryVignette,
  botanicalPaper,
  cyberGrid,
  inkWash,
}

/// Readability protection veil layered above scenic backgrounds.
enum SceneBackdropScrim { none, soft, vignette, strong }

/// Immutable descriptor for a scenic background rendered above L0/L1 micro-textures.
class SceneBackdropSpec {
  const SceneBackdropSpec({
    this.kind = SceneBackdropKind.none,
    this.preset = SceneBackdropPreset.galleryVignette,
    this.assetPath,
    this.accentColor,
    this.secondaryColor,
    this.scrim = SceneBackdropScrim.vignette,
    this.intensity = 0.65,
    this.blurSigma = 0.0,
  });

  const SceneBackdropSpec.preset(
    this.preset, {
    this.accentColor,
    this.secondaryColor,
    this.scrim = SceneBackdropScrim.vignette,
    this.intensity = 0.65,
  })  : kind = SceneBackdropKind.preset,
        assetPath = null,
        blurSigma = 0.0;

  const SceneBackdropSpec.image({
    required String this.assetPath,
    this.accentColor,
    this.secondaryColor,
    this.scrim = SceneBackdropScrim.strong,
    this.intensity = 0.85,
    this.blurSigma = 0.0,
  })  : kind = SceneBackdropKind.image,
        preset = SceneBackdropPreset.galleryVignette;

  final SceneBackdropKind kind;
  final SceneBackdropPreset preset;
  final String? assetPath;
  final Color? accentColor;
  final Color? secondaryColor;
  final SceneBackdropScrim scrim;
  final double intensity;
  final double blurSigma;
}

/// Renders an atmospheric scene preset or offline asset image with OKLCH color
/// harmonization and a configurable readability scrim beneath foreground UI.
class SceneBackdropLayer extends StatelessWidget {
  const SceneBackdropLayer({
    super.key,
    required this.spec,
    required this.baseColor,
    this.accentColor,
    this.secondaryColor,
  });

  final SceneBackdropSpec spec;
  final Color baseColor;
  final Color? accentColor;
  final Color? secondaryColor;

  @override
  Widget build(BuildContext context) {
    if (spec.kind == SceneBackdropKind.none) {
      return const SizedBox.shrink();
    }
    final isDark = relativeLuminance(baseColor) < 0.35;
    final resolvedAccent = spec.accentColor ??
        accentColor ??
        (isDark ? const Color(0xFF4FD1C5) : const Color(0xFF2B6CB0));
    final resolvedSecondary = spec.secondaryColor ??
        secondaryColor ??
        (isDark ? const Color(0xFF8B5CF6) : const Color(0xFF5A67D8));
    final clampedIntensity = spec.intensity.clamp(0.0, 1.0);

    final Widget scenic =
        spec.kind == SceneBackdropKind.image && (spec.assetPath?.isNotEmpty ?? false)
            ? _buildImageBackdrop(spec, baseColor, clampedIntensity)
            : CustomPaint(
                painter: _SceneBackdropPainter(
                  preset: spec.preset,
                  baseColor: baseColor,
                  accent: resolvedAccent,
                  secondary: resolvedSecondary,
                  isDark: isDark,
                  intensity: clampedIntensity,
                ),
                child: const SizedBox.expand(),
              );

    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        scenic,
        if (spec.scrim != SceneBackdropScrim.none)
          _buildScrim(spec.scrim, baseColor, isDark),
      ],
    );
  }

  Widget _buildImageBackdrop(
    SceneBackdropSpec spec,
    Color baseColor,
    double intensity,
  ) {
    Widget img = Opacity(
      opacity: intensity,
      child: Image.asset(
        spec.assetPath!,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
      ),
    );
    if (spec.blurSigma > 0.1) {
      img = ImageFiltered(
        imageFilter: ui.ImageFilter.blur(
          sigmaX: spec.blurSigma,
          sigmaY: spec.blurSigma,
        ),
        child: img,
      );
    }
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        img,
        ColoredBox(color: baseColor.withValues(alpha: 0.22)),
      ],
    );
  }

  Widget _buildScrim(
    SceneBackdropScrim scrim,
    Color baseColor,
    bool isDark,
  ) {
    switch (scrim) {
      case SceneBackdropScrim.none:
        return const SizedBox.shrink();
      case SceneBackdropScrim.soft:
        return DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: <Color>[
                baseColor.withValues(alpha: isDark ? 0.14 : 0.18),
                baseColor.withValues(alpha: isDark ? 0.20 : 0.22),
              ],
            ),
          ),
        );
      case SceneBackdropScrim.vignette:
        return DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(0.0, -0.08),
              radius: 1.05,
              colors: <Color>[
                baseColor.withValues(alpha: 0.0),
                baseColor.withValues(alpha: isDark ? 0.18 : 0.14),
                baseColor.withValues(alpha: isDark ? 0.46 : 0.32),
              ],
              stops: const <double>[0.42, 0.78, 1.0],
            ),
          ),
        );
      case SceneBackdropScrim.strong:
        return ColoredBox(
          color: baseColor.withValues(alpha: isDark ? 0.52 : 0.48),
        );
    }
  }
}

class _SceneBackdropPainter extends CustomPainter {
  const _SceneBackdropPainter({
    required this.preset,
    required this.baseColor,
    required this.accent,
    required this.secondary,
    required this.isDark,
    required this.intensity,
  });

  final SceneBackdropPreset preset;
  final Color baseColor;
  final Color accent;
  final Color secondary;
  final bool isDark;
  final double intensity;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || intensity <= 0.0) return;
    switch (preset) {
      case SceneBackdropPreset.starfield:
        _paintStarfield(canvas, size);
      case SceneBackdropPreset.auroraMist:
        _paintAuroraMist(canvas, size);
      case SceneBackdropPreset.galleryVignette:
        _paintGalleryVignette(canvas, size);
      case SceneBackdropPreset.botanicalPaper:
        _paintBotanicalPaper(canvas, size);
      case SceneBackdropPreset.cyberGrid:
        _paintCyberGrid(canvas, size);
      case SceneBackdropPreset.inkWash:
        _paintInkWash(canvas, size);
    }
  }

  void _radialGlow(
    Canvas canvas, {
    required Offset center,
    required double radius,
    required Color color,
    required double alpha,
  }) {
    final a = alpha.clamp(0.0, 0.65);
    final paint = Paint()
      ..shader = RadialGradient(
        colors: <Color>[
          color.withValues(alpha: a),
          color.withValues(alpha: a * 0.38),
          color.withValues(alpha: 0.0),
        ],
        stops: const <double>[0.0, 0.5, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, paint);
  }

  void _paintStarfield(Canvas canvas, Size size) {
    final span = math.max(size.width, size.height);
    final washScale = isDark ? 0.42 : 0.24;
    _radialGlow(
      canvas,
      center: Offset(size.width * 0.16, size.height * 0.18),
      radius: span * 0.62,
      color: accent,
      alpha: washScale * intensity,
    );
    _radialGlow(
      canvas,
      center: Offset(size.width * 0.84, size.height * 0.26),
      radius: span * 0.56,
      color: secondary,
      alpha: washScale * 0.9 * intensity,
    );
    _radialGlow(
      canvas,
      center: Offset(size.width * 0.5, size.height * 0.88),
      radius: span * 0.5,
      color: Color.lerp(accent, secondary, 0.5) ?? accent,
      alpha: washScale * 0.65 * intensity,
    );

    final minSide = math.min(size.width, size.height);
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = accent.withValues(alpha: (isDark ? 0.22 : 0.16) * intensity);
    final upper = Offset(size.width * 0.86, size.height * 0.12);
    canvas.drawCircle(upper, minSide * 0.44, ringPaint);
    canvas.drawCircle(
      upper,
      minSide * 0.68,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9
        ..color = secondary.withValues(alpha: (isDark ? 0.16 : 0.12) * intensity),
    );
    canvas.drawCircle(
      Offset(size.width * 0.08, size.height * 0.94),
      minSide * 0.52,
      ringPaint,
    );

    final rng = math.Random(0x5741);
    final starTone = isDark ? const Color(0xFFFFFFFF) : accent;
    for (var i = 0; i < 64; i += 1) {
      final bright = i % 8 == 0;
      final cx = rng.nextDouble() * size.width;
      final cy = rng.nextDouble() * size.height;
      final r = bright ? 1.8 + rng.nextDouble() * 0.9 : 0.7 + rng.nextDouble() * 1.0;
      final alpha = ((bright ? 0.52 : 0.28) * intensity).clamp(0.0, 0.8);
      final color = bright ? starTone : Color.lerp(starTone, secondary, 0.35)!;
      canvas.drawCircle(Offset(cx, cy), r, Paint()..color = color.withValues(alpha: alpha));
      if (!bright) continue;
      final arm = r * 3.1;
      final spark = Paint()
        ..strokeWidth = 0.9
        ..strokeCap = StrokeCap.round
        ..color = color.withValues(alpha: alpha * 0.75);
      canvas.drawLine(Offset(cx - arm, cy), Offset(cx + arm, cy), spark);
      canvas.drawLine(Offset(cx, cy - arm), Offset(cx, cy + arm), spark);
    }
  }

  void _paintAuroraMist(Canvas canvas, Size size) {
    final span = math.max(size.width, size.height);
    final a = (isDark ? 0.44 : 0.28) * intensity;
    _radialGlow(
      canvas,
      center: Offset(size.width * 0.12, size.height * 0.20),
      radius: span * 0.65,
      color: accent,
      alpha: a,
    );
    _radialGlow(
      canvas,
      center: Offset(size.width * 0.85, size.height * 0.15),
      radius: span * 0.58,
      color: secondary,
      alpha: a * 0.85,
    );
    _radialGlow(
      canvas,
      center: Offset(size.width * 0.55, size.height * 0.82),
      radius: span * 0.62,
      color: Color.lerp(accent, secondary, 0.45) ?? accent,
      alpha: a * 0.72,
    );
    final ribbon = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: <Color>[
          accent.withValues(alpha: 0.0),
          accent.withValues(alpha: a * 0.42),
          secondary.withValues(alpha: a * 0.36),
          secondary.withValues(alpha: 0.0),
        ],
        stops: const <double>[0.08, 0.36, 0.64, 0.92],
      ).createShader(Offset.zero & size);
    final path = Path()
      ..moveTo(0, size.height * 0.42)
      ..quadraticBezierTo(size.width * 0.35, size.height * 0.16, size.width, size.height * 0.34)
      ..lineTo(size.width, size.height * 0.66)
      ..quadraticBezierTo(size.width * 0.58, size.height * 0.82, 0, size.height * 0.58)
      ..close();
    canvas.drawPath(path, ribbon);
  }

  void _paintGalleryVignette(Canvas canvas, Size size) {
    final span = math.max(size.width, size.height);
    _radialGlow(
      canvas,
      center: Offset(size.width * 0.5, size.height * 0.12),
      radius: span * 0.72,
      color: Color.lerp(baseColor, isDark ? accent : const Color(0xFFFFFFFF), isDark ? 0.35 : 0.65)!,
      alpha: (isDark ? 0.38 : 0.55) * intensity,
    );
    final frameRect = Rect.fromLTWH(16, 16, math.max(0, size.width - 32), math.max(0, size.height - 32));
    if (frameRect.width > 40 && frameRect.height > 40) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(frameRect, const Radius.circular(10)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0
          ..color = accent.withValues(alpha: (isDark ? 0.22 : 0.16) * intensity),
      );
    }
  }

  void _paintBotanicalPaper(Canvas canvas, Size size) {
    final span = math.max(size.width, size.height);
    final washAlpha = (isDark ? 0.26 : 0.20) * intensity;
    _radialGlow(
      canvas,
      center: Offset(size.width * 0.08, size.height * 0.10),
      radius: span * 0.54,
      color: accent,
      alpha: washAlpha,
    );
    _radialGlow(
      canvas,
      center: Offset(size.width * 0.94, size.height * 0.90),
      radius: span * 0.52,
      color: secondary,
      alpha: washAlpha * 0.9,
    );
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.15
      ..strokeCap = StrokeCap.round
      ..color = accent.withValues(alpha: (isDark ? 0.24 : 0.18) * intensity);

    final stemL = Path()
      ..moveTo(0, size.height * 0.92)
      ..quadraticBezierTo(size.width * 0.08, size.height * 0.62, size.width * 0.16, size.height * 0.32);
    canvas.drawPath(stemL, stroke);
    final stemR = Path()
      ..moveTo(size.width, size.height * 0.08)
      ..quadraticBezierTo(size.width * 0.91, size.height * 0.34, size.width * 0.84, size.height * 0.58);
    canvas.drawPath(stemR, stroke);

    for (var i = 0; i < 4; i += 1) {
      final frac = 0.25 + i * 0.18;
      final lx = size.width * (0.04 + frac * 0.12);
      final ly = size.height * (0.90 - frac * 0.54);
      canvas.drawArc(
        Rect.fromCenter(center: Offset(lx + 14, ly), width: 30, height: 14),
        math.pi,
        math.pi * 0.85,
        false,
        stroke,
      );
      final rx = size.width * (0.96 - frac * 0.11);
      final ry = size.height * (0.10 + frac * 0.44);
      canvas.drawArc(
        Rect.fromCenter(center: Offset(rx - 14, ry), width: 30, height: 14),
        0.0,
        math.pi * 0.85,
        false,
        stroke,
      );
    }
  }

  void _paintCyberGrid(Canvas canvas, Size size) {
    final span = math.max(size.width, size.height);
    _radialGlow(
      canvas,
      center: Offset(size.width * 0.5, size.height * 0.95),
      radius: span * 0.60,
      color: accent,
      alpha: (isDark ? 0.36 : 0.20) * intensity,
    );
    _radialGlow(
      canvas,
      center: Offset(size.width * 0.88, size.height * 0.12),
      radius: span * 0.40,
      color: secondary,
      alpha: (isDark ? 0.28 : 0.16) * intensity,
    );
    final gridPaint = Paint()
      ..strokeWidth = 0.9
      ..color = accent.withValues(alpha: (isDark ? 0.18 : 0.12) * intensity);
    const step = 44.0;
    for (var x = 0.0; x <= size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (var y = 0.0; y <= size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    final horizonY = size.height * 0.62;
    canvas.drawLine(
      Offset(0, horizonY),
      Offset(size.width, horizonY),
      Paint()
        ..strokeWidth = 1.4
        ..color = secondary.withValues(alpha: (isDark ? 0.38 : 0.22) * intensity),
    );
  }

  void _paintInkWash(Canvas canvas, Size size) {
    final ink = isDark ? accent : Color.lerp(const Color(0xFF1F2329), accent, 0.28)!;
    final softAlpha = (isDark ? 0.24 : 0.16) * intensity;
    final band1 = Paint()
      ..shader = LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: <Color>[
          ink.withValues(alpha: softAlpha * 1.15),
          ink.withValues(alpha: softAlpha * 0.35),
          ink.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, size.height * 0.56, size.width, size.height * 0.44));
    final ridge1 = Path()
      ..moveTo(0, size.height)
      ..lineTo(0, size.height * 0.78)
      ..quadraticBezierTo(size.width * 0.24, size.height * 0.60, size.width * 0.52, size.height * 0.72)
      ..quadraticBezierTo(size.width * 0.78, size.height * 0.84, size.width, size.height * 0.66)
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(ridge1, band1);

    final ridge2 = Path()
      ..moveTo(0, size.height)
      ..lineTo(0, size.height * 0.88)
      ..quadraticBezierTo(size.width * 0.34, size.height * 0.72, size.width * 0.66, size.height * 0.80)
      ..quadraticBezierTo(size.width * 0.86, size.height * 0.86, size.width, size.height * 0.78)
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(ridge2, Paint()..color = ink.withValues(alpha: softAlpha * 0.65));

    _radialGlow(
      canvas,
      center: Offset(size.width * 0.80, size.height * 0.18),
      radius: math.min(size.width, size.height) * 0.45,
      color: secondary,
      alpha: softAlpha * 0.85,
    );
  }

  @override
  bool shouldRepaint(covariant _SceneBackdropPainter oldDelegate) =>
      preset != oldDelegate.preset ||
      baseColor != oldDelegate.baseColor ||
      accent != oldDelegate.accent ||
      secondary != oldDelegate.secondary ||
      isDark != oldDelegate.isDark ||
      intensity != oldDelegate.intensity;
}
