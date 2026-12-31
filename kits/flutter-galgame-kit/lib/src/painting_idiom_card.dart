import 'dart:math' as math;
import 'package:flutter/widgets.dart';
import 'package:flutter_shader_kit/flutter_shader_kit.dart';
import 'galgame_presets.dart';

/// Renders content using one of the 4 orthogonal NPR painting idioms
/// (平涂 / 赛璐璐 / 半厚涂 / 厚涂).
class PaintingIdiomSurface extends StatelessWidget {
  const PaintingIdiomSurface({
    super.key,
    required this.idiom,
    required this.child,
    this.padding = const EdgeInsets.all(14),
  });

  final PaintingIdiom idiom;
  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    switch (idiom) {
      case PaintingIdiom.flat:
        return FlatGraphicSurface(
          baseColor: const Color(0xFFFFF7F4),
          tintColor: const Color(0xFFF7BDD0),
          outlineColor: const Color(0xFF9E4266),
          padding: padding,
          child: child,
        );
      case PaintingIdiom.cel:
        return CelShadedSurface(
          baseColor: const Color(0xFFF4F1FF),
          terminatorColor: const Color(0xFFFF7A95),
          shadowColor: const Color(0xFF5D68AE),
          halftone: 0.65,
          padding: padding,
          child: child,
        );
      case PaintingIdiom.semiImpasto:
        return SemiImpastoSurface(
          baseColor: const Color(0xFFEEF4FA),
          bounceColor: const Color(0xFF6B9DD4),
          outlineColor: const Color(0xFF33496B),
          padding: padding,
          child: child,
        );
      case PaintingIdiom.impasto:
        return ImpastoOilSurface(
          warmColor: const Color(0xFFEBC88F),
          coolColor: const Color(0xFF4F698D),
          ridgeStrength: 1.15,
          canvasStrength: 0.9,
          padding: padding,
          child: child,
        );
    }
  }
}

/// Rich offline vector illustration canvas representing 3 Galgame scenes
/// (0: Sakura Slope, 1: Summer Sea, 2: Moonlit Cathedral Mansion).
/// Wrapped in [KuwaharaPainterlyOverlay] strictly on the art layer — NEVER over text.
class GalgameSceneArtwork extends StatelessWidget {
  const GalgameSceneArtwork({
    super.key,
    required this.sceneIndex,
    this.kuwaharaEnabled = false,
    this.brushRadius = 2.8,
    this.strength = 0.92,
  });

  final int sceneIndex;
  final bool kuwaharaEnabled;
  final double brushRadius;
  final double strength;

  @override
  Widget build(BuildContext context) {
    return KuwaharaPainterlyOverlay(
      enabled: kuwaharaEnabled,
      brushRadius: brushRadius,
      strength: strength,
      canvasTooth: 0.55,
      child: CustomPaint(
        painter: _GalgameScenePainter(sceneIndex: sceneIndex % 3),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _GalgameScenePainter extends CustomPainter {
  const _GalgameScenePainter({required this.sceneIndex});

  final int sceneIndex;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final w = size.width;
    final h = size.height;

    if (sceneIndex == 0) {
      // Scene 0: Sakura Spring Slope
      canvas.drawRect(
        rect,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF8ECAE6), Color(0xFFFDE4EC), Color(0xFFFFF5E8)],
          ).createShader(rect),
      );
      canvas.drawCircle(
        Offset(w * 0.78, h * 0.24),
        h * 0.22,
        Paint()..color = const Color(0xAAFFFBE0),
      );
      _drawHill(canvas, size, 0.58, 0.08, const Color(0xFFB8A2C9));
      _drawHill(canvas, size, 0.68, 0.06, const Color(0xFF8FA88B));
      _drawHill(canvas, size, 0.79, 0.05, const Color(0xFF6B8E67));
      // Sakura canopy clusters
      final blossomColors = [
        const Color(0xFFF9A8C9),
        const Color(0xFFFCC7DC),
        const Color(0xFFFFE1EE),
      ];
      for (int i = 0; i < 14; i++) {
        final cx = (i < 7 ? 0.04 + i * 0.055 : 0.68 + (i - 7) * 0.055) * w;
        final cy = (0.14 + (i % 3) * 0.09) * h;
        final r = (22 + (i % 4) * 11).toDouble();
        canvas.drawCircle(Offset(cx, cy), r, Paint()..color = blossomColors[i % 3]);
      }
      // Subtle floating petals
      final petalPaint = Paint()..color = const Color(0xFFFFF0F6);
      for (int i = 0; i < 18; i++) {
        final px = ((i * 73) % 100) / 100.0 * w;
        final py = ((i * 41) % 82) / 100.0 * h;
        canvas.drawOval(Rect.fromCenter(center: Offset(px, py), width: 7, height: 3.5), petalPaint);
      }
    } else if (sceneIndex == 1) {
      // Scene 1: Summer Sea & Golden Clouds (Key style)
      canvas.drawRect(
        rect,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1D6FA3), Color(0xFF6FC3DF), Color(0xFFFFE3B3)],
          ).createShader(rect),
      );
      // Cumulus clouds
      final cloud = Paint()..color = const Color(0xEEFFFFFF);
      for (int i = 0; i < 7; i++) {
        canvas.drawCircle(
          Offset(w * (0.16 + i * 0.11), h * (0.34 - math.sin(i * 0.7) * 0.08)),
          28 + (i % 3) * 14,
          cloud,
        );
      }
      // Sea plane + shimmer streaks
      final seaRect = Rect.fromLTWH(0, h * 0.56, w, h * 0.44);
      canvas.drawRect(
        seaRect,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF2896B8), Color(0xFF164F70)],
          ).createShader(seaRect),
      );
      final glint = Paint()..color = const Color(0xAAFFF4CE);
      for (int i = 0; i < 12; i++) {
        final y = h * (0.60 + i * 0.03);
        final rw = w * (0.06 + (i % 4) * 0.06);
        canvas.drawRect(Rect.fromCenter(center: Offset(w * 0.52, y), width: rw, height: 2.5), glint);
      }
      _drawHill(canvas, size, 0.57, 0.09, const Color(0xFF1F4E5F));
    } else {
      // Scene 2: Moonlit Cathedral Stained-Glass Mansion (Mahoyo style)
      canvas.drawRect(
        rect,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0A1026), Color(0xFF1E2952), Color(0xFF3E2F5B)],
          ).createShader(rect),
      );
      // Giant luminous crescent moon halo
      canvas.drawCircle(
        Offset(w * 0.50, h * 0.30),
        h * 0.25,
        Paint()..color = const Color(0x30FCE6A2),
      );
      canvas.drawCircle(
        Offset(w * 0.50, h * 0.30),
        h * 0.14,
        Paint()..color = const Color(0xFFFDF0C4),
      );
      // Stained glass lancet arches
      final lead = Paint()
        ..color = const Color(0xFF0D1120)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5;
      for (int i = 0; i < 5; i++) {
        final cx = w * (0.14 + i * 0.18);
        final pane = Rect.fromCenter(center: Offset(cx, h * 0.56), width: w * 0.12, height: h * 0.52);
        final paneCol = i.isEven ? const Color(0x55608CE8) : const Color(0x55E5A95C);
        canvas.drawRRect(RRect.fromRectAndRadius(pane, const Radius.circular(48)), Paint()..color = paneCol);
        canvas.drawRRect(RRect.fromRectAndRadius(pane, const Radius.circular(48)), lead);
      }
      // Crisp distant skyline silhouette
      canvas.drawRect(Rect.fromLTWH(0, h * 0.78, w, h * 0.22), Paint()..color = const Color(0xFF0B0D18));
    }
  }

  void _drawHill(Canvas canvas, Size size, double baseY, double amp, Color color) {
    final path = Path()..moveTo(0, size.height);
    for (int i = 0; i <= 20; i++) {
      final x = size.width * (i / 20.0);
      final y = size.height * (baseY + math.sin(i * 0.45) * amp);
      path.lineTo(x, y);
    }
    path.lineTo(size.width, size.height);
    path.close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_GalgameScenePainter old) => old.sceneIndex != sceneIndex;
}
