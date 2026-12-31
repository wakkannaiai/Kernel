import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/widgets.dart';

/// Loads and manages lifecycle state for both GLSL 460 texture/pattern shaders
/// bundled inside `flutter_texture_kit`.
class TextureKitController extends ChangeNotifier {
  TextureKitController({
    this.animationsEnabled = true,
    ValueNotifier<Offset?>? globalPointer,
  })  : _ownsPointer = globalPointer == null,
        globalPointer = globalPointer ?? ValueNotifier<Offset?>(null);

  final bool animationsEnabled;
  final bool _ownsPointer;
  ui.FragmentProgram? _reliefProgram;
  ui.FragmentProgram? _proceduralProgram;
  ui.FragmentProgram? _gamePatternProgram;
  ui.FragmentProgram? _painterlyPatternProgram;
  ui.FragmentProgram? _craftPatternProgram;

  bool loaded = false;
  bool enabled = true;

  /// High-frequency global pointer notifier so cursor movement never rebuilds trees.
  /// Pass a shared notifier to synchronize lighting across kits without coupling them.
  final ValueNotifier<Offset?> globalPointer;

  ui.FragmentProgram? get reliefProgram => _reliefProgram;
  ui.FragmentProgram? get proceduralProgram => _proceduralProgram;
  ui.FragmentProgram? get gamePatternProgram => _gamePatternProgram;
  ui.FragmentProgram? get painterlyPatternProgram => _painterlyPatternProgram;
  ui.FragmentProgram? get craftPatternProgram => _craftPatternProgram;

  Future<void> load() async {
    try {
      final results = await Future.wait([
        _loadWithFallback('tactile_texture_relief.frag'),
        _loadWithFallback('procedural_pattern_engine.frag'),
        _loadWithFallback('game_pattern_engine.frag'),
        _loadWithFallback('painterly_pattern_engine.frag'),
        _loadWithFallback('craft_pattern_engine.frag'),
      ]);
      _reliefProgram = results[0];
      _proceduralProgram = results[1];
      _gamePatternProgram = results[2];
      _painterlyPatternProgram = results[3];
      _craftPatternProgram = results[4];
    } finally {
      loaded = true;
      notifyListeners();
    }
  }

  Future<ui.FragmentProgram?> _loadWithFallback(String fileName) async {
    final ui.FragmentProgram? pkgProg =
        await _tryLoadProgram('packages/flutter_texture_kit/shaders/$fileName');
    if (pkgProg != null) return pkgProg;
    return _tryLoadProgram('shaders/$fileName');
  }

  Future<ui.FragmentProgram?> _tryLoadProgram(String assetPath) async {
    try {
      return await ui.FragmentProgram.fromAsset(assetPath);
    } catch (error) {
      debugPrint('Texture shader load skipped ($assetPath): $error');
      return null;
    }
  }

  void setEnabled(bool value) {
    if (enabled == value) return;
    enabled = value;
    notifyListeners();
  }

  void toggleEnabled() => setEnabled(!enabled);

  @override
  void dispose() {
    if (_ownsPointer) {
      globalPointer.dispose();
    }
    super.dispose();
  }
}

/// Provides a shared [TextureKitController] to descendant pattern backdrops.
class TextureKitScope extends InheritedNotifier<TextureKitController> {
  const TextureKitScope({
    super.key,
    required TextureKitController controller,
    required super.child,
  }) : super(notifier: controller);

  static TextureKitController? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<TextureKitScope>()
        ?.notifier;
  }

  static TextureKitController of(BuildContext context) {
    final TextureKitController? ctrl = maybeOf(context);
    assert(ctrl != null, 'TextureKitScope not found in widget tree.');
    return ctrl!;
  }
}

/// Caches `ui.FragmentShader` instances per [ui.FragmentProgram] on [State]
/// and disposes them only in [State.dispose] (never inside `paint`).
mixin TextureCachedShaderMixin<T extends StatefulWidget> on State<T> {
  final Map<ui.FragmentProgram, ui.FragmentShader> _cachedShaders = {};

  ui.FragmentShader shaderFor(ui.FragmentProgram program) {
    return _cachedShaders.putIfAbsent(program, () => program.fragmentShader());
  }

  @override
  void dispose() {
    for (final shader in _cachedShaders.values) {
      shader.dispose();
    }
    _cachedShaders.clear();
    super.dispose();
  }
}

/// Decodes and caches seamless `512×512` `ui.Image` tiles once per asset path.
class TactileImageCache {
  static final Map<String, ui.Image> _resolved = {};
  static final Map<String, Future<ui.Image?>> _inFlight = {};

  static ui.Image? cached(String assetPath) => _resolved[assetPath];

  static Future<ui.Image?> load(String assetPath) {
    final ui.Image? hit = _resolved[assetPath];
    if (hit != null) return Future<ui.Image?>.value(hit);
    return _inFlight.putIfAbsent(assetPath, () async {
      try {
        final ByteData? data = await _tryLoadAsset(
          'packages/flutter_texture_kit/$assetPath',
        ) ?? await _tryLoadAsset(assetPath);
        if (data == null) return null;
        final ui.Codec codec =
            await ui.instantiateImageCodec(data.buffer.asUint8List());
        final ui.FrameInfo frame = await codec.getNextFrame();
        _resolved[assetPath] = frame.image;
        return frame.image;
      } catch (error) {
        debugPrint('Texture load failed ($assetPath): $error');
        return null;
      } finally {
        _inFlight.remove(assetPath);
      }
    });
  }

  static Future<ByteData?> _tryLoadAsset(String key) async {
    try {
      return await rootBundle.load(key);
    } catch (_) {
      return null;
    }
  }
}
