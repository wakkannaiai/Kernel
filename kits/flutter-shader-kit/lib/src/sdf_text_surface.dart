import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import 'shader_palette.dart';
import 'shader_registry.dart';

/// Built-in TextMeshPro (TMP)-style stylized display typography presets.
enum SdfTextPreset {
  clean,
  horologyGold,
  anodizedMetal,
  letterpressDeboss,
  clayEmboss,
  neonBloom,
  stickerOutline,
  risoPrint,
  iridescentFoil,
}

/// Face shading mode consumed by `shaders/text_tmp_surface.frag`.
enum SdfTextFaceMode {
  solid(0),
  gradient(1),
  brushedMetal(2),
  goldFoil(3),
  iridescence(4),
  risoHalftone(5);

  const SdfTextFaceMode(this.shaderValue);
  final int shaderValue;
}

/// Immutable 5-layer TMP-style parameter stack (Face, Outline, Bevel, Underlay, Glow)
/// rendered over a zero-atlas Signed JFA+1 distance field.
class SdfTextStyleSpec {
  const SdfTextStyleSpec({
    this.faceMode = SdfTextFaceMode.solid,
    this.faceDilate = 0.0,
    this.faceSoftness = 0.0,
    this.faceColor,
    this.faceSecondaryColor,
    this.outlineWidth = 0.0,
    this.outlineSoftness = 0.3,
    this.outlineColor,
    this.bevelWidth = 1.6,
    this.bevelDepth = 0.0,
    this.bevelRoundness = 0.5,
    this.lightAngle = -2.25,
    this.underlayOffset = Offset.zero,
    this.underlayDilate = 0.0,
    this.underlaySoftness = 1.2,
    this.underlayColor,
    this.underlayOpacity = 0.0,
    this.glowOffset = 0.0,
    this.glowInner = 1.5,
    this.glowOuter = 6.0,
    this.glowPower = 2.0,
    this.glowColor,
    this.glowIntensity = 0.0,
  });

  final SdfTextFaceMode faceMode;
  final double faceDilate;
  final double faceSoftness;
  final Color? faceColor;
  final Color? faceSecondaryColor;

  final double outlineWidth;
  final double outlineSoftness;
  final Color? outlineColor;

  final double bevelWidth;
  final double bevelDepth;
  final double bevelRoundness;
  final double lightAngle;

  final Offset underlayOffset;
  final double underlayDilate;
  final double underlaySoftness;
  final Color? underlayColor;
  final double underlayOpacity;

  final double glowOffset;
  final double glowInner;
  final double glowOuter;
  final double glowPower;
  final Color? glowColor;
  final double glowIntensity;

  /// True for face shaders whose appearance animates continuously over `uTime`.
  bool get isAnimated =>
      faceMode == SdfTextFaceMode.goldFoil ||
      faceMode == SdfTextFaceMode.iridescence;

  /// Minimum transparent logical padding required around glyphs so outward effects never clip.
  double get requiredPadPx {
    final double faceReach = math.max(0.0, faceDilate) + faceSoftness + 1.0;
    final double outlineReach = faceReach + outlineWidth + outlineSoftness;
    final double glowReach = glowIntensity > 0.001
        ? math.max(0.0, glowOffset) + glowOuter + 2.0
        : 0.0;
    final double underlayReach = underlayOpacity > 0.001
        ? math.max(underlayOffset.dx.abs(), underlayOffset.dy.abs()) +
            math.max(0.0, underlayDilate) +
            underlaySoftness * 1.6 +
            2.0
        : 0.0;
    return math.max(
      10.0,
      math.max(math.max(outlineReach, glowReach), underlayReach) + 4.0,
    );
  }

  /// Resolves a balanced preset anchored to the active [ShaderKitPalette].
  factory SdfTextStyleSpec.fromPreset(
    SdfTextPreset preset,
    ShaderKitPalette palette,
  ) {
    final bool isDark = palette.isDark;
    switch (preset) {
      case SdfTextPreset.clean:
        return SdfTextStyleSpec(
          faceMode: SdfTextFaceMode.solid,
          faceColor: palette.ink,
          faceSecondaryColor: palette.inkSecondary,
        );
      case SdfTextPreset.horologyGold:
        final Color goldMid = isDark
            ? const Color(0xFFE7C46E)
            : const Color(0xFF83520C);
        final Color goldDeep = isDark
            ? const Color(0xFF8E6322)
            : const Color(0xFF422603);
        return SdfTextStyleSpec(
          faceMode: SdfTextFaceMode.goldFoil,
          faceColor: goldMid,
          faceSecondaryColor: goldDeep,
          bevelWidth: 2.0,
          bevelDepth: 1.05,
          bevelRoundness: 0.35,
          lightAngle: -2.2,
          underlayOffset: const Offset(0, 2.0),
          underlaySoftness: 2.4,
          underlayColor: isDark ? const Color(0xFF000000) : const Color(0xFF3B2810),
          underlayOpacity: isDark ? 0.65 : 0.36,
        );
      case SdfTextPreset.anodizedMetal:
        return SdfTextStyleSpec(
          faceMode: SdfTextFaceMode.brushedMetal,
          faceColor: isDark
              ? Color.lerp(palette.ink, palette.accent, 0.14)!
              : Color.lerp(palette.ink, palette.accent, 0.28)!,
          faceSecondaryColor: isDark
              ? Color.lerp(palette.surfaceCard, palette.ink, 0.42)!
              : Color.lerp(palette.ink, palette.surfaceCard, 0.32)!,
          bevelWidth: 1.9,
          bevelDepth: 1.15,
          bevelRoundness: 0.22,
          lightAngle: -2.3,
          underlayOffset: const Offset(0, 2.2),
          underlaySoftness: 2.0,
          underlayColor: const Color(0xFF000000),
          underlayOpacity: isDark ? 0.58 : 0.22,
        );
      case SdfTextPreset.letterpressDeboss:
        return SdfTextStyleSpec(
          faceMode: SdfTextFaceMode.solid,
          faceColor: isDark
              ? Color.lerp(palette.surfaceCard, palette.ink, 0.52)!
              : Color.lerp(palette.ink, palette.surfaceCard, 0.16)!,
          bevelWidth: 1.8,
          bevelDepth: -1.15,
          bevelRoundness: 0.55,
          lightAngle: -2.35,
          underlayOffset: const Offset(0, 1.1),
          underlaySoftness: 0.6,
          underlayColor: isDark
              ? Color.lerp(palette.ink, const Color(0xFFFFFFFF), 0.18)!
              : const Color(0xFFFFFFFF),
          underlayOpacity: isDark ? 0.22 : 0.78,
        );
      case SdfTextPreset.clayEmboss:
        return SdfTextStyleSpec(
          faceMode: SdfTextFaceMode.gradient,
          faceColor: Color.lerp(palette.accent, palette.surfaceCard, isDark ? 0.2 : 0.1)!,
          faceSecondaryColor: Color.lerp(palette.accent, palette.ink, 0.28)!,
          faceDilate: 0.35,
          bevelWidth: 2.6,
          bevelDepth: 1.25,
          bevelRoundness: 1.0,
          lightAngle: -2.15,
          outlineWidth: 1.1,
          outlineSoftness: 0.45,
          outlineColor: isDark ? const Color(0xFF1A1822) : const Color(0xFFFFFFFF),
          underlayOffset: const Offset(0, 3.0),
          underlayDilate: 0.6,
          underlaySoftness: 2.8,
          underlayColor: Color.lerp(palette.accent, const Color(0xFF000000), 0.55)!,
          underlayOpacity: isDark ? 0.55 : 0.32,
        );
      case SdfTextPreset.neonBloom:
        return SdfTextStyleSpec(
          faceMode: SdfTextFaceMode.solid,
          faceColor: Color.lerp(palette.accent, const Color(0xFFFFFFFF), isDark ? 0.72 : 0.18)!,
          outlineWidth: 0.8,
          outlineSoftness: 0.6,
          outlineColor: palette.accent,
          glowOffset: 0.0,
          glowInner: 1.5,
          glowOuter: isDark ? 10.5 : 7.0,
          glowPower: isDark ? 2.0 : 2.5,
          glowColor: palette.accent,
          glowIntensity: isDark ? 1.12 : 0.58,
        );
      case SdfTextPreset.stickerOutline:
        final Color outerRing = isDark
            ? const Color(0xFF18181B)
            : const Color(0xFFFFFFFF);
        return SdfTextStyleSpec(
          faceMode: SdfTextFaceMode.gradient,
          faceColor: Color.lerp(palette.accent, const Color(0xFFFFFFFF), isDark ? 0.12 : 0.0)!,
          faceSecondaryColor: Color.lerp(palette.accent, palette.ink, isDark ? 0.18 : 0.34)!,
          outlineWidth: 3.2,
          outlineSoftness: 0.28,
          outlineColor: outerRing,
          underlayOffset: const Offset(2.0, 3.0),
          underlayDilate: 3.0,
          underlaySoftness: 0.65,
          underlayColor: palette.outline,
          underlayOpacity: isDark ? 0.75 : 0.42,
        );
      case SdfTextPreset.risoPrint:
        return SdfTextStyleSpec(
          faceMode: SdfTextFaceMode.risoHalftone,
          faceColor: palette.ink,
          faceSecondaryColor: palette.accent,
          underlayOffset: const Offset(2.4, 1.8),
          underlayDilate: 0.0,
          underlaySoftness: 0.2,
          underlayColor: palette.accent,
          underlayOpacity: isDark ? 0.72 : 0.68,
        );
      case SdfTextPreset.iridescentFoil:
        return SdfTextStyleSpec(
          faceMode: SdfTextFaceMode.iridescence,
          faceColor: palette.accent,
          faceSecondaryColor: palette.accentSecondary,
          bevelWidth: 1.7,
          bevelDepth: 0.85,
          bevelRoundness: 0.6,
          lightAngle: -2.2,
          underlayOffset: const Offset(0, 2.0),
          underlaySoftness: 2.2,
          underlayColor: const Color(0xFF000000),
          underlayOpacity: isDark ? 0.50 : 0.18,
        );
    }
  }

  SdfTextStyleSpec copyWith({
    SdfTextFaceMode? faceMode,
    double? faceDilate,
    double? faceSoftness,
    Color? faceColor,
    Color? faceSecondaryColor,
    double? outlineWidth,
    double? outlineSoftness,
    Color? outlineColor,
    double? bevelWidth,
    double? bevelDepth,
    double? bevelRoundness,
    double? lightAngle,
    Offset? underlayOffset,
    double? underlayDilate,
    double? underlaySoftness,
    Color? underlayColor,
    double? underlayOpacity,
    double? glowOffset,
    double? glowInner,
    double? glowOuter,
    double? glowPower,
    Color? glowColor,
    double? glowIntensity,
  }) {
    return SdfTextStyleSpec(
      faceMode: faceMode ?? this.faceMode,
      faceDilate: faceDilate ?? this.faceDilate,
      faceSoftness: faceSoftness ?? this.faceSoftness,
      faceColor: faceColor ?? this.faceColor,
      faceSecondaryColor: faceSecondaryColor ?? this.faceSecondaryColor,
      outlineWidth: outlineWidth ?? this.outlineWidth,
      outlineSoftness: outlineSoftness ?? this.outlineSoftness,
      outlineColor: outlineColor ?? this.outlineColor,
      bevelWidth: bevelWidth ?? this.bevelWidth,
      bevelDepth: bevelDepth ?? this.bevelDepth,
      bevelRoundness: bevelRoundness ?? this.bevelRoundness,
      lightAngle: lightAngle ?? this.lightAngle,
      underlayOffset: underlayOffset ?? this.underlayOffset,
      underlayDilate: underlayDilate ?? this.underlayDilate,
      underlaySoftness: underlaySoftness ?? this.underlaySoftness,
      underlayColor: underlayColor ?? this.underlayColor,
      underlayOpacity: underlayOpacity ?? this.underlayOpacity,
      glowOffset: glowOffset ?? this.glowOffset,
      glowInner: glowInner ?? this.glowInner,
      glowOuter: glowOuter ?? this.glowOuter,
      glowPower: glowPower ?? this.glowPower,
      glowColor: glowColor ?? this.glowColor,
      glowIntensity: glowIntensity ?? this.glowIntensity,
    );
  }
}

/// Zero-atlas Signed JFA+1 + TMP 5-layer stylized typography widget.
///
/// Supports arbitrary CJK/Latin/RTL/Emoji text without pre-baked font atlases by
/// baking a cached 8-bit relative-offset distance field whenever the text, style,
/// or layout width changes, then rendering Face/Outline/Bevel/Underlay/Glow in a
/// single fragment shader pass.
///
/// Reserve for display headings (`fontSize >= minShaderFontSize`, max 1–2 per view).
class SdfTextSurface extends StatefulWidget {
  const SdfTextSurface(
    this.text, {
    super.key,
    required this.style,
    this.preset = SdfTextPreset.horologyGold,
    this.spec,
    this.textAlign = TextAlign.start,
    this.maxLines,
    this.textDirection,
    this.minShaderFontSize = 20.0,
    this.animate,
  });

  final String text;
  final TextStyle style;
  final SdfTextPreset preset;
  final SdfTextStyleSpec? spec;
  final TextAlign textAlign;
  final int? maxLines;
  final TextDirection? textDirection;
  final double minShaderFontSize;
  final bool? animate;

  @override
  State<SdfTextSurface> createState() => _SdfTextSurfaceState();
}

class _SdfTextSurfaceState extends State<SdfTextSurface>
    with SingleTickerProviderStateMixin {
  AnimationController? _clock;
  final ValueNotifier<Offset?> _ptr = ValueNotifier<Offset?>(null);

  ui.FragmentProgram? _initProg;
  ui.FragmentShader? _initShader;
  ui.FragmentProgram? _stepProg;
  ui.FragmentShader? _stepShader;
  ui.FragmentProgram? _surfaceProg;
  ui.FragmentShader? _surfaceShader;

  ui.Image? _bakedJfa;
  String? _cacheKey;
  int _bakedTexW = 0;
  int _bakedTexH = 0;
  double _bakedScale = 1.0;

  ui.FragmentShader _acquireInit(ui.FragmentProgram prog) {
    if (_initProg != prog || _initShader == null) {
      _initShader?.dispose();
      _initProg = prog;
      _initShader = prog.fragmentShader();
    }
    return _initShader!;
  }

  ui.FragmentShader _acquireStep(ui.FragmentProgram prog) {
    if (_stepProg != prog || _stepShader == null) {
      _stepShader?.dispose();
      _stepProg = prog;
      _stepShader = prog.fragmentShader();
    }
    return _stepShader!;
  }

  ui.FragmentShader _acquireSurface(ui.FragmentProgram prog) {
    if (_surfaceProg != prog || _surfaceShader == null) {
      _surfaceShader?.dispose();
      _surfaceProg = prog;
      _surfaceShader = prog.fragmentShader();
    }
    return _surfaceShader!;
  }

  Animation<double> _syncClock(bool shouldAnimate) {
    if (shouldAnimate) {
      final ctrl = _clock ??= AnimationController(
        vsync: this,
        duration: const Duration(seconds: 24),
      );
      if (!ctrl.isAnimating) ctrl.repeat();
      return ctrl;
    }
    if (_clock != null && _clock!.isAnimating) {
      _clock!.stop();
    }
    return _clock ?? const AlwaysStoppedAnimation<double>(0.0);
  }

  ui.Image _bakeSignedJfa({
    required TextPainter textPainter,
    required double textW,
    required double textH,
    required double padLogical,
    required double scale,
    required ui.FragmentProgram initProg,
    required ui.FragmentProgram stepProg,
  }) {
    final int texW = math.max(1, ((textW + padLogical * 2.0) * scale).ceil());
    final int texH = math.max(1, ((textH + padLogical * 2.0) * scale).ceil());

    // Pass 0: rasterize crisp opaque-white glyph alpha mask.
    final ui.PictureRecorder maskRec = ui.PictureRecorder();
    final Canvas maskCanvas = Canvas(maskRec);
    maskCanvas.scale(scale, scale);
    textPainter.paint(maskCanvas, Offset(padLogical, padLogical));
    final ui.Picture maskPic = maskRec.endRecording();
    final ui.Image maskImg = maskPic.toImageSync(texW, texH);
    maskPic.dispose();

    // Pass 1: subpixel edge-seed initialization (A = 1.0 always).
    final ui.FragmentShader initShader = _acquireInit(initProg);
    initShader.setFloat(0, texW.toDouble());
    initShader.setFloat(1, texH.toDouble());
    initShader.setImageSampler(0, maskImg);

    ui.Image current = _renderFullscreenShader(initShader, texW, texH);
    maskImg.dispose();

    // Passes 2..N: JFA+1 ping-pong propagation; dispose each intermediate immediately.
    final ui.FragmentShader stepShader = _acquireStep(stepProg);
    final double padTex = padLogical * scale;
    final List<double> steps = padTex <= 24.0
        ? const <double>[16, 8, 4, 2, 1, 1]
        : const <double>[32, 16, 8, 4, 2, 1, 1];
    stepShader.setFloat(0, texW.toDouble());
    stepShader.setFloat(1, texH.toDouble());

    for (final double step in steps) {
      stepShader.setFloat(2, step);
      stepShader.setImageSampler(0, current);
      final ui.Image next = _renderFullscreenShader(stepShader, texW, texH);
      current.dispose();
      current = next;
    }
    return current;
  }

  ui.Image _renderFullscreenShader(ui.FragmentShader shader, int w, int h) {
    final ui.PictureRecorder rec = ui.PictureRecorder();
    final Canvas canvas = Canvas(rec);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
      Paint()..shader = shader,
    );
    final ui.Picture pic = rec.endRecording();
    final ui.Image img = pic.toImageSync(w, h);
    pic.dispose();
    return img;
  }

  @override
  void dispose() {
    _bakedJfa?.dispose();
    _initShader?.dispose();
    _stepShader?.dispose();
    _surfaceShader?.dispose();
    _clock?.dispose();
    _ptr.dispose();
    super.dispose();
  }

  Widget _buildFallback() {
    return Text(
      widget.text,
      style: widget.style,
      textAlign: widget.textAlign,
      maxLines: widget.maxLines,
      textDirection: widget.textDirection,
    );
  }

  @override
  Widget build(BuildContext context) {
    final double fontSize = widget.style.fontSize ?? 14.0;
    final ShaderController? ctrl = ShaderScope.maybeOf(context);
    final ui.FragmentProgram? initProg = ctrl?.program(ShaderId.textJfaInit);
    final ui.FragmentProgram? stepProg = ctrl?.program(ShaderId.textJfaStep);
    final ui.FragmentProgram? surfaceProg = ctrl?.program(ShaderId.textTmpSurface);

    final bool shadersReady = (ctrl?.enabled ?? false) &&
        initProg != null &&
        stepProg != null &&
        surfaceProg != null;

    if (!shadersReady || fontSize < widget.minShaderFontSize || widget.text.isEmpty) {
      return _buildFallback();
    }

    final ShaderKitPalette palette = ShaderKitPalette.of(context);
    final SdfTextStyleSpec spec =
        widget.spec ?? SdfTextStyleSpec.fromPreset(widget.preset, palette);
    final double padLogical = spec.requiredPadPx.clamp(8.0, 28.0);
    final double dpr = MediaQuery.maybeDevicePixelRatioOf(context) ?? 1.0;
    final double scale = dpr.clamp(1.0, 2.0);
    final TextDirection dir = widget.textDirection ??
        Directionality.maybeOf(context) ??
        TextDirection.ltr;
    final bool shouldAnimate =
        (widget.animate ?? (ctrl?.animationsEnabled ?? true)) && spec.isAnimated;
    final Animation<double> clock = _syncClock(shouldAnimate);

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double maxW = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : double.infinity;

        final TextPainter painter = TextPainter(
          text: TextSpan(
            text: widget.text,
            style: widget.style.copyWith(color: const Color(0xFFFFFFFF)),
          ),
          textAlign: widget.textAlign,
          textDirection: dir,
          maxLines: widget.maxLines,
        )..layout(maxWidth: maxW);

        final double textW = math.max(1.0, painter.width.ceilToDouble());
        final double textH = math.max(1.0, painter.height.ceilToDouble());
        final String key =
            '${widget.text}|${widget.style.fontFamily}|${widget.style.fontSize}|'
            '${widget.style.fontWeight}|${widget.style.letterSpacing}|'
            '${widget.style.height}|${widget.style.fontStyle}|'
            '${widget.textAlign}|${widget.maxLines}|$dir|'
            '${maxW.isFinite ? maxW.round() : -1}|$scale|${padLogical.round()}';

        if (_bakedJfa == null || _cacheKey != key) {
          _bakedJfa?.dispose();
          _bakedJfa = _bakeSignedJfa(
            textPainter: painter,
            textW: textW,
            textH: textH,
            padLogical: padLogical,
            scale: scale,
            initProg: initProg,
            stepProg: stepProg,
          );
          _bakedTexW = math.max(1, ((textW + padLogical * 2.0) * scale).ceil());
          _bakedTexH = math.max(1, ((textH + padLogical * 2.0) * scale).ceil());
          _bakedScale = scale;
          _cacheKey = key;
        }
        painter.dispose();

        final ui.Image jfaImg = _bakedJfa!;
        final ui.FragmentShader shader = _acquireSurface(surfaceProg);

        return Semantics(
          label: widget.text,
          child: SizedBox(
            width: textW,
            height: textH,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: -padLogical,
                  top: -padLogical,
                  width: textW + padLogical * 2.0,
                  height: textH + padLogical * 2.0,
                  child: MouseRegion(
                    opaque: false,
                    onHover: (e) => _ptr.value = e.localPosition,
                    onExit: (_) => _ptr.value = null,
                    child: RepaintBoundary(
                      child: CustomPaint(
                        painter: _SdfTextPainter(
                          shader: shader,
                          jfaImage: jfaImg,
                          texW: _bakedTexW,
                          texH: _bakedTexH,
                          scale: _bakedScale,
                          clock: clock,
                          pointer: _ptr,
                          palette: palette,
                          spec: spec,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SdfTextPainter extends CustomPainter {
  _SdfTextPainter({
    required this.shader,
    required this.jfaImage,
    required this.texW,
    required this.texH,
    required this.scale,
    required this.clock,
    required this.pointer,
    required this.palette,
    required this.spec,
  }) : super(repaint: Listenable.merge(<Listenable>[clock, pointer]));

  final ui.FragmentShader shader;
  final ui.Image jfaImage;
  final int texW;
  final int texH;
  final double scale;
  final Animation<double> clock;
  final ValueNotifier<Offset?> pointer;
  final ShaderKitPalette palette;
  final SdfTextStyleSpec spec;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final Offset ptr =
        pointer.value ?? Offset(size.width * 0.32, size.height * 0.38);
    final Color faceRgb = spec.faceColor ?? palette.ink;
    final Color faceSec = spec.faceSecondaryColor ?? palette.accent;
    final Color outlineRgb = spec.outlineColor ?? palette.outline;
    final Color underlayRgb = spec.underlayColor ?? const Color(0xFF000000);
    final Color glowRgb = spec.glowColor ?? palette.accent;

    shader.setFloat(0, size.width);
    shader.setFloat(1, size.height);
    shader.setFloat(2, texW.toDouble());
    shader.setFloat(3, texH.toDouble());
    shader.setFloat(4, scale);
    shader.setFloat(5, clock.value * 24.0);
    shader.setFloat(6, ptr.dx);
    shader.setFloat(7, ptr.dy);
    shader.setFloat(8, palette.isDark ? 1.0 : 0.0);

    shader.setFloat(9, spec.faceMode.shaderValue.toDouble());
    shader.setFloat(10, spec.faceDilate);
    shader.setFloat(11, spec.faceSoftness);
    shader.setFloat(12, faceRgb.r);
    shader.setFloat(13, faceRgb.g);
    shader.setFloat(14, faceRgb.b);
    shader.setFloat(15, faceSec.r);
    shader.setFloat(16, faceSec.g);
    shader.setFloat(17, faceSec.b);

    shader.setFloat(18, spec.outlineWidth);
    shader.setFloat(19, spec.outlineSoftness);
    shader.setFloat(20, outlineRgb.r);
    shader.setFloat(21, outlineRgb.g);
    shader.setFloat(22, outlineRgb.b);

    shader.setFloat(23, spec.bevelWidth);
    shader.setFloat(24, spec.bevelDepth);
    shader.setFloat(25, spec.bevelRoundness);
    shader.setFloat(26, spec.lightAngle);

    shader.setFloat(27, spec.underlayOffset.dx);
    shader.setFloat(28, spec.underlayOffset.dy);
    shader.setFloat(29, spec.underlayDilate);
    shader.setFloat(30, spec.underlaySoftness);
    shader.setFloat(31, underlayRgb.r);
    shader.setFloat(32, underlayRgb.g);
    shader.setFloat(33, underlayRgb.b);
    shader.setFloat(34, spec.underlayOpacity);

    shader.setFloat(35, spec.glowOffset);
    shader.setFloat(36, spec.glowInner);
    shader.setFloat(37, spec.glowOuter);
    shader.setFloat(38, spec.glowPower);
    shader.setFloat(39, glowRgb.r);
    shader.setFloat(40, glowRgb.g);
    shader.setFloat(41, glowRgb.b);
    shader.setFloat(42, spec.glowIntensity);

    shader.setImageSampler(0, jfaImage);
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(_SdfTextPainter old) =>
      old.shader != shader ||
      old.jfaImage != jfaImage ||
      old.texW != texW ||
      old.texH != texH ||
      old.scale != scale ||
      old.palette != palette ||
      old.spec != spec;
}
