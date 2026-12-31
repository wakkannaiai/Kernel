import 'dart:async';
import 'dart:ui' as ui;
import 'package:flutter/widgets.dart';

/// All 49 self-authored GLSL 460 fragment shaders bundled in `flutter_shader_kit`.
enum ShaderId {
  micaGrain('shaders/mica_grain_canvas.frag'),
  specularBorder('shaders/specular_border.frag'),
  auroraGlass('shaders/aurora_glass.frag'),
  voronoiCrystal('shaders/voronoi_crystal.frag'),
  anisotropicMetal('shaders/anisotropic_metal.frag'),
  halftoneDither('shaders/halftone_dither.frag'),
  blueprintGrid('shaders/blueprint_grid.frag'),
  thinFilmIridescence('shaders/thin_film_iridescence.frag'),
  subsurfaceGlow('shaders/subsurface_glow.frag'),
  clearcoatBevel('shaders/clearcoat_bevel.frag'),
  liquidGlassLens('shaders/liquid_glass_lens.frag'),
  frostedAcrylic('shaders/frosted_acrylic.frag'),
  metaballFluid('shaders/metaball_fluid.frag'),
  conicBeamBorder('shaders/conic_beam_border.frag'),
  squircleShadow('shaders/squircle_shadow.frag'),
  dissolveBurn('shaders/dissolve_burn.frag'),
  shockwaveRipple('shaders/shockwave_ripple.frag'),
  hologramGlitch('shaders/hologram_glitch.frag'),
  sdfSoftShadow('shaders/sdf_soft_shadow.frag'),
  sdfAmbientOcclusion('shaders/sdf_ambient_occlusion.frag'),
  sdfGlobalIllumination('shaders/sdf_global_illumination.frag'),
  sdfVolumetricRays('shaders/sdf_volumetric_rays.frag'),
  sdfNormalRim('shaders/sdf_normal_rim.frag'),
  sdfCausticsRefract('shaders/sdf_caustics_refract.frag'),
  recessedWell('shaders/recessed_well.frag'),
  gameResourceBar('shaders/game_resource_bar.frag'),
  radialCooldownSweep('shaders/radial_cooldown_sweep.frag'),
  crtBarrelScreen('shaders/crt_barrel_screen.frag'),
  impactChromaticVignette('shaders/impact_chromatic_vignette.frag'),
  gachaRarityBeam('shaders/gacha_rarity_beam.frag'),
  kuwaharaPainterly('shaders/kuwahara_painterly.frag'),
  flatGraphicSurface('shaders/flat_graphic_surface.frag'),
  celShadedSurface('shaders/cel_shaded_surface.frag'),
  semiImpastoSurface('shaders/semi_impasto_surface.frag'),
  impastoOilSurface('shaders/impasto_oil_surface.frag'),
  ruleTransition('shaders/rule_transition.frag'),
  komorebiBokeh('shaders/komorebi_bokeh.frag'),
  claySoftEmboss('shaders/clay_soft_emboss.frag'),
  risoMisregisterCard('shaders/riso_misregister_card.frag'),
  sumieInkBleed('shaders/sumie_ink_bleed.frag'),
  patinaBrassBevel('shaders/patina_brass_bevel.frag'),
  pixelBevelQuantize('shaders/pixel_bevel_quantize.frag'),
  carvedStoneRune('shaders/carved_stone_rune.frag'),
  wobblyInkContour('shaders/wobbly_ink_contour.frag'),
  universalFrameSdf('shaders/universal_frame_sdf.frag'),
  perimeterSweepBorder('shaders/perimeter_sweep_border.frag'),
  textJfaInit('shaders/text_jfa_init.frag'),
  textJfaStep('shaders/text_jfa_step.frag'),
  textTmpSurface('shaders/text_tmp_surface.frag');

  const ShaderId(this.assetPath);
  final String assetPath;

  /// Core shaders required on enterprise Studio cold start (`决策看板` & Fluent controls).
  static const Set<ShaderId> enterpriseCore = {
    micaGrain,
    specularBorder,
    auroraGlass,
    subsurfaceGlow,
    clearcoatBevel,
    metaballFluid,
    conicBeamBorder,
    recessedWell,
  };

  /// Combat HUD, gacha reveal, and screen FX shaders for the Game Demo tab.
  static const Set<ShaderId> gameHud = {
    gameResourceBar,
    radialCooldownSweep,
    crtBarrelScreen,
    impactChromaticVignette,
    gachaRarityBeam,
    thinFilmIridescence,
    perimeterSweepBorder,
  };

  /// Painting idioms and Bishōjo / Galgame ADV shaders for the Painting Demo tab.
  static const Set<ShaderId> galgameArt = {
    kuwaharaPainterly,
    flatGraphicSurface,
    celShadedSurface,
    semiImpastoSurface,
    impastoOilSurface,
    ruleTransition,
    komorebiBokeh,
  };

  /// Artisan craft surface shaders spanning clay, riso, sumi-e, brass, pixel, rune, and sketch styles.
  static const Set<ShaderId> craftStyles = {
    claySoftEmboss,
    risoMisregisterCard,
    sumieInkBleed,
    patinaBrassBevel,
    pixelBevelQuantize,
    carvedStoneRune,
    wobblyInkContour,
    universalFrameSdf,
  };

  /// Zero-atlas Signed JFA+1 + TMP 5-layer stylized typography shaders.
  static const Set<ShaderId> typography = {
    textJfaInit,
    textJfaStep,
    textTmpSurface,
  };
}

/// Manages scoped/lazy preloading and tunable GPU uniforms for all 46 shaders.
class ShaderController extends ChangeNotifier {
  ShaderController({
    this.animationsEnabled = true,
    this.packageName,
    ValueNotifier<Offset?>? globalPointer,
  })  : _ownsPointer = globalPointer == null,
        globalPointer = globalPointer ?? ValueNotifier<Offset?>(null);

  final bool animationsEnabled;

  /// Set to `'flutter_shader_kit'` when consumed as an external package.
  /// Leave `null` when loading assets from inside the package itself.
  final String? packageName;

  final bool _ownsPointer;
  final Map<ShaderId, ui.FragmentProgram> _programs = {};
  final Map<ShaderId, Future<bool>> _inFlight = {};
  final Set<ShaderId> _failed = {};
  bool _disposed = false;

  bool loaded = false;
  bool enabled = true;

  double grainStrength = 0.028;
  double glowStrength = 1.0;
  double specularRadius = 230.0;
  double specularIntensity = 1.0;
  double auroraWarp = 1.0;
  double glassRim = 1.0;

  /// High-frequency pointer updates live here so hovering never rebuilds widgets.
  /// Pass a shared notifier into the constructor to synchronize lighting across kits.
  final ValueNotifier<Offset?> globalPointer;

  String resolveAssetPath(ShaderId id) {
    final String? pkg = packageName;
    if (pkg == null || pkg.isEmpty) return id.assetPath;
    return 'packages/$pkg/${id.assetPath}';
  }

  ui.FragmentProgram? program(ShaderId id) {
    final ui.FragmentProgram? prog = _programs[id];
    if (prog != null) return prog;
    if (loaded &&
        enabled &&
        !_disposed &&
        !_inFlight.containsKey(id) &&
        !_failed.contains(id)) {
      scheduleMicrotask(() => ensureLoaded(id));
    }
    return null;
  }

  int get loadedCount => _programs.length;

  ui.FragmentProgram? get micaProgram => program(ShaderId.micaGrain);
  ui.FragmentProgram? get specularProgram => program(ShaderId.specularBorder);
  ui.FragmentProgram? get auroraProgram => program(ShaderId.auroraGlass);

  Future<bool> _fetchOne(ShaderId id) {
    if (_programs.containsKey(id)) return Future<bool>.value(false);
    if (_failed.contains(id)) return Future<bool>.value(false);
    final Future<bool>? pending = _inFlight[id];
    if (pending != null) return pending;

    final String path = resolveAssetPath(id);
    final Future<bool> task = () async {
      try {
        final ui.FragmentProgram prog = await ui.FragmentProgram.fromAsset(path);
        if (!_disposed) {
          _programs[id] = prog;
        }
        return true;
      } catch (error) {
        _failed.add(id);
        debugPrint('Shader load failed ($path): $error');
        return false;
      } finally {
        _inFlight.remove(id);
      }
    }();
    _inFlight[id] = task;
    return task;
  }

  /// Lazily compiles a single shader on demand if it has not been loaded yet.
  Future<void> ensureLoaded(ShaderId id) async {
    if (_disposed || _programs.containsKey(id) || _failed.contains(id)) return;
    final bool newlyLoaded = await _fetchOne(id);
    if (newlyLoaded && !_disposed) {
      notifyListeners();
    }
  }

  /// Preloads [ids] (or all [ShaderId.values] when omitted), deduplicating
  /// already-loaded, failed, and in-flight requests.
  Future<void> load({Iterable<ShaderId>? ids}) async {
    if (_disposed) return;
    final Set<ShaderId> targets = (ids ?? ShaderId.values).toSet();
    final bool wasLoaded = loaded;
    bool changed = false;
    try {
      final List<bool> results = await Future.wait(targets.map(_fetchOne));
      changed = results.any((ok) => ok);
    } finally {
      loaded = true;
      if (!_disposed && (changed || !wasLoaded)) {
        notifyListeners();
      }
    }
  }

  void setEnabled(bool value) {
    if (enabled == value) return;
    enabled = value;
    notifyListeners();
  }

  void toggleEnabled() => setEnabled(!enabled);

  void setGrainStrength(double value) {
    grainStrength = value;
    notifyListeners();
  }

  void setGlowStrength(double value) {
    glowStrength = value;
    notifyListeners();
  }

  void setSpecularRadius(double value) {
    specularRadius = value;
    notifyListeners();
  }

  void setSpecularIntensity(double value) {
    specularIntensity = value;
    notifyListeners();
  }

  void setAuroraWarpAndGlass(double value) {
    auroraWarp = value;
    glassRim = value;
    notifyListeners();
  }

  void resetDefaults() {
    grainStrength = 0.028;
    glowStrength = 1.0;
    specularRadius = 230.0;
    specularIntensity = 1.0;
    auroraWarp = 1.0;
    glassRim = 1.0;
    enabled = true;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    if (_ownsPointer) {
      globalPointer.dispose();
    }
    super.dispose();
  }
}

/// Exposes a [ShaderController] to descendant shader widgets.
class ShaderScope extends InheritedNotifier<ShaderController> {
  const ShaderScope({
    super.key,
    required ShaderController controller,
    required super.child,
  }) : super(notifier: controller);

  static ShaderController? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<ShaderScope>()?.notifier;
  }

  static ShaderController of(BuildContext context) {
    final ShaderController? ctrl = maybeOf(context);
    assert(ctrl != null, 'ShaderScope not found in widget tree.');
    return ctrl!;
  }
}

/// Caches one [ui.FragmentShader] per widget [State] and disposes it only on
/// unmount (required for Web CanvasKit rasterization safety).
mixin CachedShaderMixin<T extends StatefulWidget> on State<T> {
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
