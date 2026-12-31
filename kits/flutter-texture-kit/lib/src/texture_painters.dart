import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/widgets.dart';
import 'texture_catalog.dart';
import 'texture_controller.dart';

class ProceduralPatternPainter extends CustomPainter {
  ProceduralPatternPainter({
    required this.shader,
    required this.controller,
    required this.boxKey,
    required this.baseColor,
    required this.scale,
    required this.strength,
    required this.patternId,
    required this.ambientMode,
    required this.clock,
  }) : super(
          repaint: Listenable.merge([
            controller.globalPointer,
            controller,
            ?clock,
          ]),
        );

  final ui.FragmentShader shader;
  final TextureKitController controller;
  final GlobalKey boxKey;
  final Color baseColor;
  final double scale;
  final double strength;
  final double patternId;
  final AmbientWashMode ambientMode;
  final Animation<double>? clock;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final Rect rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = baseColor);

    Offset localPtr = Offset(size.width * 0.36, size.height * 0.28);
    final Offset? globalPos = controller.globalPointer.value;
    if (globalPos != null) {
      final RenderObject? ro = boxKey.currentContext?.findRenderObject();
      if (ro is RenderBox && ro.hasSize && ro.attached) {
        localPtr = ro.globalToLocal(globalPos);
      }
    }

    final double seconds = (clock?.value ?? 0.0) * 30.0;
    shader.setFloat(0, size.width);
    shader.setFloat(1, size.height);
    shader.setFloat(2, localPtr.dx);
    shader.setFloat(3, localPtr.dy);
    shader.setFloat(4, baseColor.r);
    shader.setFloat(5, baseColor.g);
    shader.setFloat(6, baseColor.b);
    shader.setFloat(7, scale);
    shader.setFloat(8, strength);
    shader.setFloat(9, patternId);
    shader.setFloat(10, ambientMode.shaderValue);
    shader.setFloat(11, seconds);

    canvas.drawRect(rect, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(ProceduralPatternPainter oldDelegate) {
    return oldDelegate.shader != shader ||
        oldDelegate.baseColor != baseColor ||
        oldDelegate.scale != scale ||
        oldDelegate.strength != strength ||
        oldDelegate.patternId != patternId ||
        oldDelegate.ambientMode != ambientMode ||
        oldDelegate.clock != clock;
  }
}

class TactileShaderPainter extends CustomPainter {
  TactileShaderPainter({
    required this.shader,
    required this.tileImage,
    required this.controller,
    required this.boxKey,
    required this.baseColor,
    required this.mode,
    required this.ambientMode,
    required this.strength,
    required this.tileScalePx,
    required this.relief,
  }) : super(repaint: Listenable.merge([controller.globalPointer, controller]));

  final ui.FragmentShader shader;
  final ui.Image tileImage;
  final TextureKitController controller;
  final GlobalKey boxKey;
  final Color baseColor;
  final TactileRenderMode mode;
  final AmbientWashMode ambientMode;
  final double strength;
  final double tileScalePx;
  final double relief;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final Rect rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = baseColor);

    Offset localPtr = Offset(size.width * 0.36, size.height * 0.28);
    final Offset? globalPos = controller.globalPointer.value;
    if (globalPos != null) {
      final RenderObject? ro = boxKey.currentContext?.findRenderObject();
      if (ro is RenderBox && ro.hasSize && ro.attached) {
        localPtr = ro.globalToLocal(globalPos);
      }
    }

    shader.setFloat(0, size.width);
    shader.setFloat(1, size.height);
    shader.setFloat(2, localPtr.dx);
    shader.setFloat(3, localPtr.dy);
    shader.setFloat(4, baseColor.r);
    shader.setFloat(5, baseColor.g);
    shader.setFloat(6, baseColor.b);
    shader.setFloat(7, tileScalePx);
    shader.setFloat(8, strength);
    shader.setFloat(9, relief);
    shader.setFloat(10, mode.shaderMode);
    shader.setFloat(11, ambientMode.shaderValue);
    shader.setImageSampler(0, tileImage);

    canvas.drawRect(rect, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(TactileShaderPainter oldDelegate) {
    return oldDelegate.shader != shader ||
        oldDelegate.tileImage != tileImage ||
        oldDelegate.baseColor != baseColor ||
        oldDelegate.mode != mode ||
        oldDelegate.ambientMode != ambientMode ||
        oldDelegate.strength != strength ||
        oldDelegate.tileScalePx != tileScalePx ||
        oldDelegate.relief != relief;
  }
}

class TactileFallbackPainter extends CustomPainter {
  TactileFallbackPainter({
    required this.baseColor,
    required this.tileImage,
    required this.strength,
    required this.tileScale,
    required this.mode,
  });

  final Color baseColor;
  final ui.Image? tileImage;
  final double strength;
  final double tileScale;
  final TactileRenderMode mode;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final Rect rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = baseColor);
    final ui.Image? img = tileImage;
    if (img == null || !mode.usesTexture) return;

    final Float64List matrix = Float64List.fromList([
      tileScale, 0, 0, 0,
      0, tileScale, 0, 0,
      0, 0, 1, 0,
      0, 0, 0, 1,
    ]);
    final ui.ImageShader imgShader = ui.ImageShader(
      img,
      ui.TileMode.repeated,
      ui.TileMode.repeated,
      matrix,
    );
    final double alpha = (strength * 5.0).clamp(0.0, 0.9);
    final BlendMode blend = mode == TactileRenderMode.overlay
        ? BlendMode.overlay
        : BlendMode.softLight;
    canvas.saveLayer(
      rect,
      Paint()..color = Color.fromRGBO(255, 255, 255, alpha),
    );
    canvas.drawRect(rect, Paint()..shader = imgShader..blendMode = blend);
    canvas.restore();
  }

  @override
  bool shouldRepaint(TactileFallbackPainter oldDelegate) {
    return oldDelegate.baseColor != baseColor ||
        oldDelegate.tileImage != tileImage ||
        oldDelegate.strength != strength ||
        oldDelegate.tileScale != tileScale ||
        oldDelegate.mode != mode;
  }
}
