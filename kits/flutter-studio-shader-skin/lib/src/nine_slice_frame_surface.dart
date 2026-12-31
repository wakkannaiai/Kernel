import 'dart:ui' as ui;
import 'package:flutter/services.dart' show ByteData, rootBundle;
import 'package:flutter/widgets.dart';

/// Immutable configuration describing a shader-recolored 9-slice frame overlay.
class StudioNineSliceFrameConfig {
  const StudioNineSliceFrameConfig({
    required this.assetPath,
    this.slicePx = 148.0,
    this.scale = 6.4,
    this.outset = 3.0,
    this.topLevelOnly = true,
    this.minWellWidth = 180.0,
    this.minWellHeight = 110.0,
  });

  final String assetPath;
  final double slicePx;
  final double scale;
  final double outset;
  final bool topLevelOnly;
  final double minWellWidth;
  final double minWellHeight;
}

/// Tracks surface nesting depth so skins can frame top-level panels while keeping
/// nested cards and wells uncluttered with hairline borders.
class StudioSurfaceNestingScope extends InheritedWidget {
  const StudioSurfaceNestingScope({
    super.key,
    required this.depth,
    required super.child,
  });

  final int depth;

  static int depthOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<StudioSurfaceNestingScope>()?.depth ?? 0;

  @override
  bool updateShouldNotify(covariant StudioSurfaceNestingScope oldWidget) =>
      oldWidget.depth != depth;
}

/// Decodes and caches 512x512 RGBA 9-slice frame assets once per asset path.
class NineSliceFrameAssetCache {
  static final Map<String, ui.Image> _resolved = <String, ui.Image>{};
  static final Map<String, Future<ui.Image?>> _inFlight = <String, Future<ui.Image?>>{};

  static ui.Image? cached(String assetPath) => _resolved[assetPath];

  static Future<ui.Image?> load(String assetPath) {
    final hit = _resolved[assetPath];
    if (hit != null) return Future<ui.Image?>.value(hit);
    return _inFlight.putIfAbsent(assetPath, () async {
      try {
        final ByteData data = await rootBundle.load(assetPath);
        final ui.Codec codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
        final ui.FrameInfo frame = await codec.getNextFrame();
        _resolved[assetPath] = frame.image;
        return frame.image;
      } catch (error) {
        debugPrint('9-slice frame load failed ($assetPath): $error');
        return null;
      } finally {
        _inFlight.remove(assetPath);
      }
    });
  }

  static void clear() {
    for (final img in _resolved.values) {
      img.dispose();
    }
    _resolved.clear();
    _inFlight.clear();
  }
}

/// Loads the bundled GLSL 460 9-slice dynamic color-mood recoloring shader.
Future<ui.FragmentProgram?> loadNineSliceRecolorProgram() async {
  for (final asset in const <String>[
    'packages/flutter_studio_shader_skin/shaders/nine_slice_recolor.frag',
    'shaders/nine_slice_recolor.frag',
  ]) {
    try {
      return await ui.FragmentProgram.fromAsset(asset);
    } catch (_) {}
  }
  return null;
}

/// Paints a 9-slice border asset dynamically recolored to the active OKLCH mood
/// via GLSL 460, falling back safely to [Image.asset] `centerSlice` while loading.
class NineSliceRecolorOverlay extends StatefulWidget {
  const NineSliceRecolorOverlay({
    super.key,
    required this.config,
    required this.program,
    required this.borderColor,
    required this.accentColor,
    required this.accentSecondary,
    required this.inkColor,
    required this.isDark,
  });

  final StudioNineSliceFrameConfig config;
  final ui.FragmentProgram? program;
  final Color borderColor;
  final Color accentColor;
  final Color accentSecondary;
  final Color inkColor;
  final bool isDark;

  @override
  State<NineSliceRecolorOverlay> createState() => _NineSliceRecolorOverlayState();
}

class _NineSliceRecolorOverlayState extends State<NineSliceRecolorOverlay> {
  ui.Image? _image;
  ui.FragmentShader? _shader;
  String? _loadingPath;

  @override
  void initState() {
    super.initState();
    _syncImage();
    _syncShader();
  }

  @override
  void didUpdateWidget(covariant NineSliceRecolorOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.config.assetPath != widget.config.assetPath) {
      _syncImage();
    }
    if (oldWidget.program != widget.program) {
      _shader?.dispose();
      _shader = null;
      _syncShader();
    }
  }

  void _syncImage() {
    final path = widget.config.assetPath;
    final hit = NineSliceFrameAssetCache.cached(path);
    if (hit != null) {
      _image = hit;
      _loadingPath = path;
      return;
    }
    _image = null;
    _loadingPath = path;
    NineSliceFrameAssetCache.load(path).then((img) {
      if (!mounted || _loadingPath != path) return;
      setState(() => _image = img);
    });
  }

  void _syncShader() {
    final prog = widget.program;
    if (prog != null && _shader == null) {
      _shader = prog.fragmentShader();
    }
  }

  @override
  void dispose() {
    _shader?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shader = _shader;
    final image = _image;
    final cfg = widget.config;
    if (shader != null && image != null) {
      return CustomPaint(
        painter: _NineSliceRecolorPainter(
          shader: shader,
          image: image,
          slicePx: cfg.slicePx,
          scale: cfg.scale,
          borderColor: widget.borderColor,
          accentColor: widget.accentColor,
          accentSecondary: widget.accentSecondary,
          inkColor: widget.inkColor,
          isDark: widget.isDark,
        ),
      );
    }
    final logicalSize = 512.0 / cfg.scale;
    final ls = cfg.slicePx / cfg.scale;
    return LayoutBuilder(
      builder: (_, box) {
        if (box.maxWidth < ls * 2 + 4 || box.maxHeight < ls * 2 + 4) {
          return const SizedBox.shrink();
        }
        return Image.asset(
          cfg.assetPath,
          scale: cfg.scale,
          centerSlice: Rect.fromLTRB(
            ls,
            ls,
            logicalSize - ls,
            logicalSize - ls,
          ),
          fit: BoxFit.fill,
          filterQuality: FilterQuality.medium,
          errorBuilder: (_, _, _) => const SizedBox.shrink(),
        );
      },
    );
  }
}

class _NineSliceRecolorPainter extends CustomPainter {
  const _NineSliceRecolorPainter({
    required this.shader,
    required this.image,
    required this.slicePx,
    required this.scale,
    required this.borderColor,
    required this.accentColor,
    required this.accentSecondary,
    required this.inkColor,
    required this.isDark,
  });

  final ui.FragmentShader shader;
  final ui.Image image;
  final double slicePx;
  final double scale;
  final Color borderColor;
  final Color accentColor;
  final Color accentSecondary;
  final Color inkColor;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    shader.setFloat(0, size.width);
    shader.setFloat(1, size.height);
    shader.setFloat(2, slicePx);
    shader.setFloat(3, scale);
    shader.setFloat(4, borderColor.r);
    shader.setFloat(5, borderColor.g);
    shader.setFloat(6, borderColor.b);
    shader.setFloat(7, accentColor.r);
    shader.setFloat(8, accentColor.g);
    shader.setFloat(9, accentColor.b);
    shader.setFloat(10, accentSecondary.r);
    shader.setFloat(11, accentSecondary.g);
    shader.setFloat(12, accentSecondary.b);
    shader.setFloat(13, inkColor.r);
    shader.setFloat(14, inkColor.g);
    shader.setFloat(15, inkColor.b);
    shader.setFloat(16, isDark ? 1.0 : 0.0);
    shader.setImageSampler(0, image);
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(covariant _NineSliceRecolorPainter oldDelegate) =>
      oldDelegate.shader != shader ||
      oldDelegate.image != image ||
      oldDelegate.slicePx != slicePx ||
      oldDelegate.scale != scale ||
      oldDelegate.borderColor != borderColor ||
      oldDelegate.accentColor != accentColor ||
      oldDelegate.accentSecondary != accentSecondary ||
      oldDelegate.inkColor != inkColor ||
      oldDelegate.isDark != isDark;
}
