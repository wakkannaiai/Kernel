import 'dart:ui' as ui;
import 'package:flutter/widgets.dart';
import 'scene_backdrop.dart';
import 'svg_doodle_overlay.dart';
import 'texture_catalog.dart';
import 'texture_controller.dart';
import 'texture_painters.dart';
import 'texture_wcag.dart';

/// Unified 3-engine backdrop supporting Nano Banana 50%-gray seamless tiles,
/// pure-float GLSL 460 procedural patterns (0..17), and pure-vector SVG
/// sparse doodle wallpaper — all orthogonally layered over an L0 ambient wash.
class TactileTextureBackdrop extends StatefulWidget {
  const TactileTextureBackdrop({
    super.key,
    required this.spec,
    required this.baseColor,
    this.mode = TactileRenderMode.glslRelief,
    this.ambientMode = AmbientWashMode.pure,
    this.strength = 0.06,
    this.tileScale = 1.0,
    this.relief = 1.0,
    this.sharedClock,
    this.sceneBackdrop,
    this.accentColor,
    this.secondaryColor,
    this.child,
  });

  final TactileTextureSpec spec;
  final Color baseColor;
  final TactileRenderMode mode;
  final AmbientWashMode ambientMode;
  final double strength;
  final double tileScale;
  final double relief;
  final Animation<double>? sharedClock;
  final SceneBackdropSpec? sceneBackdrop;
  final Color? accentColor;
  final Color? secondaryColor;
  final Widget? child;

  @override
  State<TactileTextureBackdrop> createState() => _TactileTextureBackdropState();
}

class _TactileTextureBackdropState extends State<TactileTextureBackdrop>
    with TextureCachedShaderMixin {
  final GlobalKey _boxKey = GlobalKey();
  ui.Image? _tileImage;
  String? _loadedPath;

  @override
  void initState() {
    super.initState();
    _syncAsset();
  }

  @override
  void didUpdateWidget(covariant TactileTextureBackdrop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.spec.assetPath != widget.spec.assetPath) {
      _syncAsset();
    }
  }

  void _syncAsset() {
    final String? path = widget.spec.assetPath;
    if (path == null) {
      _tileImage = null;
      _loadedPath = null;
      return;
    }
    final ui.Image? cached = TactileImageCache.cached(path);
    if (cached != null) {
      _tileImage = cached;
      _loadedPath = path;
      return;
    }
    _loadedPath = path;
    TactileImageCache.load(path).then((img) {
      if (!mounted || _loadedPath != path) return;
      setState(() => _tileImage = img);
    });
  }

  Widget _buildAmbientUnderlay(TextureKitController? ctrl) {
    final ui.FragmentProgram? procProg = ctrl?.proceduralProgram;
    if (procProg != null && ctrl != null && ctrl.enabled) {
      return CustomPaint(
        painter: ProceduralPatternPainter(
          shader: shaderFor(procProg),
          controller: ctrl,
          boxKey: _boxKey,
          baseColor: widget.baseColor,
          scale: widget.tileScale,
          strength: 0.0,
          patternId: -1.0,
          ambientMode: widget.ambientMode,
          clock: null,
        ),
      );
    }
    return ColoredBox(color: widget.baseColor);
  }

  Widget _buildBackground(TextureKitController? ctrl) {
    if (!widget.mode.usesTexture) {
      if (widget.ambientMode == AmbientWashMode.pure) {
        return ColoredBox(color: widget.baseColor);
      }
      return _buildAmbientUnderlay(ctrl);
    }

    if (widget.spec.engine == PatternEngineKind.svgVector) {
      final bool isDark = relativeLuminance(widget.baseColor) < 0.35;
      return Stack(
        fit: StackFit.expand,
        children: [
          _buildAmbientUnderlay(ctrl),
          SvgDoodleOverlay(
            isDark: isDark,
            tileScale: widget.tileScale,
            strength: widget.strength,
          ),
        ],
      );
    }

    if (widget.spec.engine == PatternEngineKind.glslProcedural) {
      final int pid = widget.spec.proceduralId ?? 0;
      final bool isCraft = pid >= 26;
      final bool isPainterly = !isCraft && pid >= 22;
      final bool isGame = !isCraft && !isPainterly && pid >= 18;
      final ui.FragmentProgram? prog = isCraft
          ? ctrl?.craftPatternProgram
          : (isPainterly
              ? ctrl?.painterlyPatternProgram
              : (isGame ? ctrl?.gamePatternProgram : ctrl?.proceduralProgram));
      final int localId =
          isCraft ? pid - 26 : (isPainterly ? pid - 22 : (isGame ? pid - 18 : pid));
      if (prog != null && ctrl != null && ctrl.enabled) {
        return CustomPaint(
          painter: ProceduralPatternPainter(
            shader: shaderFor(prog),
            controller: ctrl,
            boxKey: _boxKey,
            baseColor: widget.baseColor,
            scale: widget.tileScale,
            strength: widget.strength,
            patternId: localId.toDouble(),
            ambientMode: widget.ambientMode,
            clock: widget.spec.animated ? widget.sharedClock : null,
          ),
        );
      }
      return ColoredBox(color: widget.baseColor);
    }

    final ui.FragmentProgram? prog = ctrl?.reliefProgram;
    final ui.Image? image = _tileImage;
    final bool useShader =
        image != null && prog != null && ctrl != null && ctrl.enabled;

    return CustomPaint(
      painter: useShader
          ? TactileShaderPainter(
              shader: shaderFor(prog),
              tileImage: image,
              controller: ctrl,
              boxKey: _boxKey,
              baseColor: widget.baseColor,
              mode: widget.mode,
              ambientMode: widget.ambientMode,
              strength: widget.strength,
              tileScalePx: 512.0 * widget.tileScale,
              relief: widget.relief,
            )
          : TactileFallbackPainter(
              baseColor: widget.baseColor,
              tileImage: image,
              strength: widget.strength,
              tileScale: widget.tileScale,
              mode: widget.mode,
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final TextureKitController? ctrl = TextureKitScope.maybeOf(context);
    final SceneBackdropSpec? scene = widget.sceneBackdrop;
    final bool hasScene = scene != null && scene.kind != SceneBackdropKind.none;
    return Stack(
      key: _boxKey,
      fit: StackFit.passthrough,
      children: [
        Positioned.fill(
          child: RepaintBoundary(
            child: hasScene
                ? Stack(
                    fit: StackFit.expand,
                    children: [
                      _buildBackground(ctrl),
                      IgnorePointer(
                        child: ExcludeSemantics(
                          child: SceneBackdropLayer(
                            spec: scene,
                            baseColor: widget.baseColor,
                            accentColor: widget.accentColor,
                            secondaryColor: widget.secondaryColor,
                          ),
                        ),
                      ),
                    ],
                  )
                : _buildBackground(ctrl),
          ),
        ),
        ?widget.child,
      ],
    );
  }
}
