import 'dart:ui' as ui;
import 'package:flutter/widgets.dart';

/// Manages loading, global pointer coordinates, and toggle state for the
/// bundled GLSL 460 `svg_foil_mask.frag` material shader.
class SvgFoilShaderController extends ChangeNotifier {
  SvgFoilShaderController({
    this.animationsEnabled = true,
    ValueNotifier<Offset?>? globalPointer,
  })  : _ownsPointer = globalPointer == null,
        globalPointer = globalPointer ?? ValueNotifier<Offset?>(null);

  final bool animationsEnabled;
  final bool _ownsPointer;
  ui.FragmentProgram? _foilProgram;

  bool loaded = false;
  bool enabled = true;

  /// High-frequency global pointer notifier so cursor movement never rebuilds trees.
  /// Pass a shared notifier to synchronize lighting across kits without coupling them.
  final ValueNotifier<Offset?> globalPointer;

  ui.FragmentProgram? get foilProgram => _foilProgram;

  /// Loads `svg_foil_mask.frag` from the package bundle or local app asset path.
  Future<void> load() async {
    try {
      _foilProgram = await _tryLoadProgram(
        'packages/flutter_svg_kit/shaders/svg_foil_mask.frag',
      );
      _foilProgram ??= await _tryLoadProgram('shaders/svg_foil_mask.frag');
    } finally {
      loaded = true;
      notifyListeners();
    }
  }

  Future<ui.FragmentProgram?> _tryLoadProgram(String assetPath) async {
    try {
      return await ui.FragmentProgram.fromAsset(assetPath);
    } catch (error) {
      debugPrint('SVG foil shader load skipped ($assetPath): $error');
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

/// Provides a shared [SvgFoilShaderController] to descendant SVG widgets.
class SvgFoilShaderScope extends InheritedNotifier<SvgFoilShaderController> {
  const SvgFoilShaderScope({
    super.key,
    required SvgFoilShaderController controller,
    required super.child,
  }) : super(notifier: controller);

  static SvgFoilShaderController? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<SvgFoilShaderScope>()
        ?.notifier;
  }

  static SvgFoilShaderController of(BuildContext context) {
    final SvgFoilShaderController? ctrl = maybeOf(context);
    assert(ctrl != null, 'SvgFoilShaderScope not found in widget tree.');
    return ctrl!;
  }
}

/// Caches a single [ui.FragmentShader] instance per [State] and disposes it
/// only in [State.dispose] (never inside `shaderCallback` or `paint`).
mixin SvgCachedShaderMixin<T extends StatefulWidget> on State<T> {
  ui.FragmentProgram? _cachedProgram;
  ui.FragmentShader? _cachedShader;

  ui.FragmentShader shaderFor(ui.FragmentProgram program) {
    if (_cachedProgram != program || _cachedShader == null) {
      _cachedShader?.dispose();
      _cachedProgram = program;
      _cachedShader = program.fragmentShader();
    }
    return _cachedShader!;
  }

  @override
  void dispose() {
    _cachedShader?.dispose();
    super.dispose();
  }
}
