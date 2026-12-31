import 'dart:io';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_texture_kit/flutter_texture_kit.dart';

void main() {
  test('catalog holds 35 unique patterns across 12 categories with assets on disk', () {
    expect(kAllPatterns.length, 35);
    expect(kAllPatterns.map((p) => p.id).toSet().length, 35);
    expect(
      kAllPatterns.map((p) => p.category).toSet().length,
      PatternCategory.values.length,
    );
    expect(File('shaders/tactile_texture_relief.frag').existsSync(), isTrue);
    expect(File('shaders/procedural_pattern_engine.frag').existsSync(), isTrue);
    expect(File('shaders/game_pattern_engine.frag').existsSync(), isTrue);
    expect(File('shaders/painterly_pattern_engine.frag').existsSync(), isTrue);
    expect(File('shaders/craft_pattern_engine.frag').existsSync(), isTrue);

    final nano = kAllPatterns
        .where((p) => p.engine == PatternEngineKind.nanoBanana)
        .toList();
    expect(nano.length, 4);
    for (final spec in nano) {
      expect(
        File(spec.assetPath!).existsSync(),
        isTrue,
        reason: 'Missing texture file: ${spec.assetPath}',
      );
    }
  });

  test('every texture shader implements all ambient wash branches including aurora', () {
    final fragFiles = Directory('shaders')
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.frag'))
        .toList()
      ..sort((a, b) => a.path.compareTo(b.path));
    expect(fragFiles.length, 5);
    for (final file in fragFiles) {
      final src = file.readAsStringSync();
      expect(src, contains('step(0.5, ambientMode)'), reason: 'Missing mica in ${file.path}');
      expect(src, contains('step(1.5, ambientMode)'), reason: 'Missing aurora in ${file.path}');
      expect(src, contains('step(2.5, ambientMode)'), reason: 'Missing vignette in ${file.path}');
    }
  });

  test('WCAG contrast math handles extremes and worst-case texture peaks', () {
    expect(
      computeWcagContrast(const Color(0xFF000000), const Color(0xFFFFFFFF)),
      closeTo(21.0, 0.01),
    );
    final double nominal = computeWcagContrast(
      const Color(0xFFF4F6FA),
      const Color(0xFF141821),
    );
    final double worst = computeWorstCaseWcagContrast(
      const Color(0xFFF4F6FA),
      const Color(0xFF141821),
      0.085,
    );
    expect(worst, lessThan(nominal));
    expect(worst, greaterThan(7.0));
  });

  testWidgets('mounts TactileTextureBackdrop across all 3 engines', (
    tester,
  ) async {
    final TextureKitController ctrl = TextureKitController(
      animationsEnabled: false,
    );
    addTearDown(ctrl.dispose);

    final washi = kAllPatterns.firstWhere((p) => p.id == 'washi_paper');
    final clous = kAllPatterns.firstWhere((p) => p.id == 'clous_de_paris');
    final doodle =
        kAllPatterns.firstWhere((p) => p.id == 'minimal_doodle_wallpaper');
    final xuan = kAllPatterns.firstWhere((p) => p.id == 'gold_fleck_xuan');

    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: TextureKitScope(
          controller: ctrl,
          child: Column(
            children: [
              SizedBox(
                width: 240,
                height: 120,
                child: TactileTextureBackdrop(
                  spec: washi,
                  baseColor: const Color(0xFFF7F4EE),
                  ambientMode: AmbientWashMode.mica,
                  child: const Text('Washi'),
                ),
              ),
              SizedBox(
                width: 240,
                height: 120,
                child: TactileTextureBackdrop(
                  spec: clous,
                  baseColor: const Color(0xFF141821),
                  ambientMode: AmbientWashMode.aurora,
                  child: const Text('Clous'),
                ),
              ),
              SizedBox(
                width: 240,
                height: 120,
                child: TactileTextureBackdrop(
                  spec: doodle,
                  baseColor: const Color(0xFFF7F4EE),
                  ambientMode: AmbientWashMode.pure,
                  child: const Text('Doodle'),
                ),
              ),
              SizedBox(
                width: 240,
                height: 120,
                child: TactileTextureBackdrop(
                  spec: xuan,
                  baseColor: const Color(0xFFF4EFE6),
                  ambientMode: AmbientWashMode.vignette,
                  child: const Text('GoldXuan'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Washi'), findsOneWidget);
    expect(find.text('Clous'), findsOneWidget);
    expect(find.text('Doodle'), findsOneWidget);
    expect(find.text('GoldXuan'), findsOneWidget);
  });

  test('disposing TextureKitController preserves externally injected globalPointer', () {
    final ValueNotifier<Offset?> shared = ValueNotifier<Offset?>(const Offset(9, 18));
    final TextureKitController ctrl = TextureKitController(
      animationsEnabled: false,
      globalPointer: shared,
    );
    expect(identical(ctrl.globalPointer, shared), isTrue);

    int notifications = 0;
    shared.addListener(() => notifications += 1);
    ctrl.dispose();

    shared.value = const Offset(27, 36);
    expect(notifications, 1);
    shared.dispose();
  });

  testWidgets('mounts SceneBackdropLayer across all presets, scrims, and missing image fallback', (
    tester,
  ) async {
    final TextureKitController ctrl = TextureKitController(
      animationsEnabled: false,
    );
    addTearDown(ctrl.dispose);
    final mica = kAllPatterns.firstWhere((p) => p.id == 'mica_film_grain');

    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: TextureKitScope(
          controller: ctrl,
          child: SingleChildScrollView(
            child: Column(
              children: [
                for (final preset in SceneBackdropPreset.values)
                  SizedBox(
                    width: 220,
                    height: 90,
                    child: TactileTextureBackdrop(
                      spec: mica,
                      baseColor: const Color(0xFF0E131B),
                      sceneBackdrop: SceneBackdropSpec.preset(
                        preset,
                        scrim: SceneBackdropScrim.values[preset.index % SceneBackdropScrim.values.length],
                      ),
                      child: Text(preset.name),
                    ),
                  ),
                SizedBox(
                  width: 220,
                  height: 90,
                  child: TactileTextureBackdrop(
                    spec: mica,
                    baseColor: const Color(0xFFEEF3F7),
                    sceneBackdrop: const SceneBackdropSpec.image(
                      assetPath: 'assets/bg/missing.png',
                      scrim: SceneBackdropScrim.strong,
                      blurSigma: 4.0,
                    ),
                    child: const Text('MissingBg'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (final preset in SceneBackdropPreset.values) {
      expect(find.text(preset.name), findsOneWidget);
    }
    expect(find.text('MissingBg'), findsOneWidget);
  });
}
