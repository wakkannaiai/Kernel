import 'dart:io';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_shader_kit/flutter_shader_kit.dart';

void main() {
  test('catalog contains 49 unique .frag files present on disk', () {
    expect(ShaderId.values.length, 49);
    final Set<String> paths = ShaderId.values.map((id) => id.assetPath).toSet();
    expect(paths.length, 49);
    for (final id in ShaderId.values) {
      expect(
        File(id.assetPath).existsSync(),
        isTrue,
        reason: 'Missing shader file: ${id.assetPath}',
      );
    }
  });

  test('scoped ShaderId subsets are disjoint and load() stays lazy/scoped', () async {
    expect(ShaderId.enterpriseCore.length, 8);
    expect(ShaderId.gameHud.length, 7);
    expect(ShaderId.galgameArt.length, 7);
    expect(ShaderId.craftStyles.length, 8);
    expect(ShaderId.typography.length, 3);
    expect(ShaderId.enterpriseCore.intersection(ShaderId.gameHud), isEmpty);
    expect(ShaderId.enterpriseCore.intersection(ShaderId.galgameArt), isEmpty);
    expect(ShaderId.enterpriseCore.intersection(ShaderId.craftStyles), isEmpty);
    expect(ShaderId.enterpriseCore.intersection(ShaderId.typography), isEmpty);
    expect(ShaderId.gameHud.intersection(ShaderId.galgameArt), isEmpty);
    expect(ShaderId.gameHud.intersection(ShaderId.craftStyles), isEmpty);
    expect(ShaderId.gameHud.intersection(ShaderId.typography), isEmpty);
    expect(ShaderId.galgameArt.intersection(ShaderId.craftStyles), isEmpty);
    expect(ShaderId.galgameArt.intersection(ShaderId.typography), isEmpty);
    expect(ShaderId.craftStyles.intersection(ShaderId.typography), isEmpty);

    final ShaderController ctrl = ShaderController(animationsEnabled: false);
    addTearDown(ctrl.dispose);
    await ctrl.load(ids: const <ShaderId>[]);
    expect(ctrl.loaded, isTrue);
    expect(ctrl.loadedCount, 0);

    // Scoped preload compiles only the 8 enterpriseCore shaders, not all 37.
    await ctrl.load(ids: ShaderId.enterpriseCore);
    expect(ctrl.loadedCount, 8);
    expect(ctrl.program(ShaderId.micaGrain), isNotNull);

    // Calling load(ids:) again with the same subset is idempotent.
    await ctrl.load(ids: ShaderId.enterpriseCore);
    expect(ctrl.loadedCount, 8);

    // Calling ensureLoaded for an out-of-subset shader lazily adds just that one.
    await ctrl.ensureLoaded(ShaderId.kuwaharaPainterly);
    expect(ctrl.loadedCount, 9);
    expect(ctrl.program(ShaderId.kuwaharaPainterly), isNotNull);

    // Unknown package prefix records failure gracefully without throwing.
    final ShaderController missing = ShaderController(
      animationsEnabled: false,
      packageName: 'nonexistent_pkg',
    );
    addTearDown(missing.dispose);
    await missing.load(ids: const <ShaderId>[ShaderId.micaGrain]);
    expect(missing.loadedCount, 0);
  });

  testWidgets('mounts representative widgets across all 6 shader families', (
    tester,
  ) async {
    final ShaderController controller = ShaderController(
      animationsEnabled: false,
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: ShaderKitTheme(
          palette: ShaderKitPalette.dark,
          child: ShaderScope(
            controller: controller,
            child: Stack(
              children: [
                const Positioned.fill(
                  child: MicaAmbientBackground(animate: false),
                ),
                SingleChildScrollView(
                  child: Column(
                    children: [
                    const SpecularSurfaceCard(child: Text('Specular')),
                    const AuroraGlassSurface(child: Text('Aurora')),
                    const VoronoiCrystalSurface(child: Text('Voronoi')),
                    const ThinFilmIridescenceCard(child: Text('Iridescence')),
                    const LiquidGlassLens(child: Text('Lens')),
                    MetaballFluidSwitch(value: true, onChanged: (_) {}),
                    const DissolveTransition(
                      progress: 0.4,
                      child: Text('Dissolve'),
                    ),
                    const SdfSoftShadowStage(child: Text('SoftShadow')),
                    const SdfGlobalIllumination2D(child: Text('GI2D')),
                    const RecessedWellSurface(child: Text('Well')),
                    const ClearcoatBevelTile(child: Text('Bevel')),
                    SubsurfaceGlowButton(
                      onPressed: () {},
                      child: const Text('Subsurface'),
                    ),
                    const GameResourceBarShader(value: 0.65, trailValue: 0.85, shieldValue: 0.2),
                    const SizedBox(width: 40, height: 40, child: RadialCooldownShader(progress: 0.4)),
                    const CrtBarrelOverlay(enabled: false, child: Text('CrtOff')),
                    const ImpactChromaticOverlay(impact: 0.0, child: Text('ImpactIdle')),
                    const SizedBox(width: 80, height: 60, child: GachaRarityBeamStage(progress: 0.8, rarity: 2, primaryColor: Color(0xFFF5B731))),
                    const FlatGraphicSurface(child: Text('FlatIdiom')),
                    const CelShadedSurface(child: Text('CelIdiom')),
                    const SemiImpastoSurface(child: Text('SemiIdiom')),
                    const ImpastoOilSurface(child: Text('ImpastoIdiom')),
                    const KuwaharaPainterlyOverlay(enabled: false, child: Text('KuwaharaOff')),
                    const RuleTransitionMask(progress: 0.0, ruleKind: 0, child: Text('RuleOff')),
                    const SizedBox(width: 80, height: 40, child: KomorebiBokehOverlay(enabled: true)),
                    const ClaySoftEmbossSurface(child: Text('ClayCraft')),
                    const RisoMisregisterCard(child: Text('RisoCraft')),
                    const SumieInkBleedSurface(child: Text('SumieCraft')),
                    const PatinaBrassBevelCard(child: Text('BrassCraft')),
                    const PixelBevelSurface(child: Text('PixelCraft')),
                    const CarvedStoneRuneSurface(child: Text('RuneCraft')),
                    const WobblyInkContourCard(child: Text('SketchCraft')),
                    const UniversalFrameSdfSurface(
                      shapeKind: UniversalFrameShapeKind.scoop,
                      child: Text('UniversalScoop'),
                    ),
                    const PerimeterSweepBorder(
                      child: Text('PerimeterSweep'),
                    ),
                    const PerimeterSweepBorder(
                      overlayOnly: true,
                      chamfered: true,
                      dualBeam: false,
                      child: SizedBox(width: 80, height: 32, child: Text('SweepOverlay')),
                    ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Specular'), findsOneWidget);
    expect(find.text('Aurora'), findsOneWidget);
    expect(find.text('Voronoi'), findsOneWidget);
    expect(find.text('Iridescence'), findsOneWidget);
    expect(find.text('Lens'), findsOneWidget);
    expect(find.text('Dissolve'), findsOneWidget);
    expect(find.text('SoftShadow'), findsOneWidget);
    expect(find.text('GI2D'), findsOneWidget);
    expect(find.text('Well'), findsOneWidget);
    expect(find.text('Bevel'), findsOneWidget);
    expect(find.text('Subsurface'), findsOneWidget);
    expect(find.text('CrtOff'), findsOneWidget);
    expect(find.text('ImpactIdle'), findsOneWidget);
    expect(find.text('FlatIdiom'), findsOneWidget);
    expect(find.text('CelIdiom'), findsOneWidget);
    expect(find.text('SemiIdiom'), findsOneWidget);
    expect(find.text('ImpastoIdiom'), findsOneWidget);
    expect(find.text('KuwaharaOff'), findsOneWidget);
    expect(find.text('RuleOff'), findsOneWidget);
    expect(find.text('ClayCraft'), findsOneWidget);
    expect(find.text('RisoCraft'), findsOneWidget);
    expect(find.text('SumieCraft'), findsOneWidget);
    expect(find.text('BrassCraft'), findsOneWidget);
    expect(find.text('PixelCraft'), findsOneWidget);
    expect(find.text('RuneCraft'), findsOneWidget);
    expect(find.text('SketchCraft'), findsOneWidget);
    expect(find.text('UniversalScoop'), findsOneWidget);
    expect(find.text('PerimeterSweep'), findsOneWidget);
    expect(find.text('SweepOverlay'), findsOneWidget);
  });

  test('disposing ShaderController preserves externally injected globalPointer', () {
    final ValueNotifier<Offset?> shared = ValueNotifier<Offset?>(const Offset(12, 24));
    final ShaderController ctrl = ShaderController(
      animationsEnabled: false,
      globalPointer: shared,
    );
    expect(identical(ctrl.globalPointer, shared), isTrue);

    int notifications = 0;
    shared.addListener(() => notifications += 1);
    ctrl.dispose();

    shared.value = const Offset(48, 60);
    expect(notifications, 1);
    shared.dispose();
  });

  test('UiColorEngine resolves all 10 OKLCH moods with WCAG, APCA, and colored lineart', () {
    expect(
      UiColorEngine.apcaContrast(const Color(0xFF000000), const Color(0xFFFFFFFF)),
      greaterThan(100.0),
    );
    expect(
      UiColorEngine.apcaContrast(const Color(0xFFFFFFFF), const Color(0xFF000000)),
      lessThan(-100.0),
    );

    for (final style in UiColorStyleId.values) {
      for (final polarity in UiColorPolarity.values) {
        final UiColorPalette palette = UiColorEngine.resolve(
          style,
          polarity: polarity,
          seedHue: 210,
          harmony: UiColorHarmony.splitComplementary,
        );
        expect(palette.polarity, polarity);
        expect(palette.seedHue, 210);
        expect(palette.accent, isNot(equals(palette.accent2)));
        expect(palette.outline, isNot(equals(const Color(0xFF000000))));
        expect(
          UiColorEngine.worstCaseContrast(palette.ink, palette.surface),
          greaterThanOrEqualTo(7.0),
          reason: '$style/$polarity ink contrast below AAA',
        );
        expect(
          UiColorEngine.worstCaseContrast(palette.inkSecondary, palette.surface),
          greaterThanOrEqualTo(4.5),
          reason: '$style/$polarity inkSecondary contrast below AA',
        );
        expect(
          UiColorEngine.worstCaseApcaContrast(palette.ink, palette.surface).abs(),
          greaterThanOrEqualTo(75.0),
          reason: '$style/$polarity ink APCA below 75',
        );
        expect(
          UiColorEngine.worstCaseApcaContrast(palette.inkSecondary, palette.surface).abs(),
          greaterThanOrEqualTo(60.0),
          reason: '$style/$polarity inkSecondary APCA below 60',
        );
        final ShaderKitPalette kitPalette = palette.toShaderPalette();
        expect(kitPalette.surfaceCard, palette.surface);
        expect(kitPalette.accent, palette.accent);
        expect(kitPalette.accentSecondary, palette.accent2);
        expect(kitPalette.outline, palette.outline);
      }
    }

    final ShaderKitPalette fromStyle = ShaderKitPalette.fromColorStyle(
      UiColorStyleId.morandiMuted,
      polarity: UiColorPolarity.dark,
      seedHue: 38,
    );
    expect(fromStyle.isDark, isTrue);
  });

  testWidgets('frame shape borders compute paths, scale cleanly, and obey concentricRadius', (
    tester,
  ) async {
    expect(concentricRadius(20, 8), 12);
    expect(concentricRadius(20, 8, opticalOffset: 2), 10);
    expect(concentricRadius(6, 12), 0);

    const Rect sampleRect = Rect.fromLTWH(0, 0, 120, 80);
    final List<OutlinedBorder> borders = [
      const ScoopRectangleBorder(radius: 14, side: BorderSide(color: Color(0xFF333333), width: 1.5)),
      const NotchRectangleBorder(notchSize: 10, side: BorderSide(color: Color(0xFF333333), width: 1.5)),
      const SteppedDecoBorder(stepSize: 6, steps: 2, side: BorderSide(color: Color(0xFF333333), width: 1.5)),
      const AsymmetricChamferBorder(
        topLeft: 0,
        topRight: 16,
        bottomRight: 0,
        bottomLeft: 16,
        side: BorderSide(color: Color(0xFF333333), width: 1.5),
      ),
      const SkewParallelogramBorder(
        slantDegrees: 12.0,
        cornerRadius: 4.0,
        doubleHairline: true,
        side: BorderSide(color: Color(0xFF333333), width: 1.5),
      ),
      const SkewParallelogramBorder(
        slantDegrees: -12.0,
        cornerRadius: 0.0,
        side: BorderSide(color: Color(0xFF333333), width: 1.5),
      ),
    ];

    const SkewParallelogramBorder baseSkew = SkewParallelogramBorder(
      slantDegrees: 12.0,
      cornerRadius: 3.0,
      doubleHairline: true,
      side: BorderSide(color: Color(0xFF222222), width: 1.5),
    );
    expect(baseSkew.copyWith(slantDegrees: 12.0), equals(baseSkew));
    expect(baseSkew.copyWith(doubleHairline: false), isNot(equals(baseSkew)));
    expect(baseSkew.copyWith(slantDegrees: 15.0).slantDegrees, 15.0);

    for (final border in borders) {
      final Path outer = border.getOuterPath(sampleRect);
      final Path inner = border.getInnerPath(sampleRect);
      expect(outer.getBounds().width, closeTo(120, 4));
      expect(inner.getBounds().width, lessThanOrEqualTo(outer.getBounds().width));
      expect(border.scale(1.5), isA<OutlinedBorder>());
    }

    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Column(
          children: borders
              .map(
                (b) => DecoratedBox(
                  decoration: ShapeDecoration(color: const Color(0xFFF5F6F7), shape: b),
                  child: const SizedBox(width: 80, height: 40),
                ),
              )
              .toList(),
        ),
      ),
    );
    expect(find.byType(DecoratedBox), findsNWidgets(6));
  });

  testWidgets('craft and painting idiom widgets inherit and react to ShaderKitTheme', (
    tester,
  ) async {
    final ShaderController ctrl = ShaderController(animationsEnabled: false);
    addTearDown(ctrl.dispose);

    final ShaderKitPalette darkPalette = ShaderKitPalette.fromColorStyle(
      UiColorStyleId.obsidianGold,
      polarity: UiColorPolarity.dark,
      seedHue: 40,
    );
    final ShaderKitPalette lightPalette = ShaderKitPalette.fromColorStyle(
      UiColorStyleId.warmEditorial,
      polarity: UiColorPolarity.light,
      seedHue: 12,
    );
    late StateSetter updateTheme;
    ShaderKitPalette active = darkPalette;

    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: StatefulBuilder(
          builder: (_, setState) {
            updateTheme = setState;
            return ShaderKitTheme(
              palette: active,
              child: ShaderScope(
                controller: ctrl,
                child: Column(
                  children: const [
                    ClaySoftEmbossSurface(key: ValueKey('clay'), child: Text('Clay')),
                    RisoMisregisterCard(key: ValueKey('riso'), child: Text('Riso')),
                    FlatGraphicSurface(key: ValueKey('flat'), child: Text('Flat')),
                    CelShadedSurface(key: ValueKey('cel'), child: Text('Cel')),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );

    Color boxColor(String key) {
      final Container box = tester.widget<Container>(
        find.descendant(
          of: find.byKey(ValueKey(key)),
          matching: find.byType(Container),
        ),
      );
      return (box.decoration! as BoxDecoration).color!;
    }

    expect(boxColor('clay'), darkPalette.surfaceCard);
    expect(boxColor('riso'), darkPalette.surfaceCard);
    expect(boxColor('flat'), darkPalette.surfaceCard);
    expect(boxColor('cel'), darkPalette.surfaceCard);

    updateTheme(() => active = lightPalette);
    await tester.pump();

    expect(boxColor('clay'), lightPalette.surfaceCard);
    expect(boxColor('riso'), lightPalette.surfaceCard);
    expect(boxColor('flat'), lightPalette.surfaceCard);
    expect(boxColor('cel'), lightPalette.surfaceCard);
  });

  testWidgets('CrtBarrelOverlay and ImpactChromaticOverlay preserve child State across toggles', (
    tester,
  ) async {
    final ShaderController ctrl = ShaderController(animationsEnabled: false);
    addTearDown(ctrl.dispose);

    bool crtOn = false;
    double impact = 0.0;
    late StateSetter outerSetState;
    int childInitCount = 0;

    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: ShaderScope(
          controller: ctrl,
          child: StatefulBuilder(
            builder: (_, setState) {
              outerSetState = setState;
              return CrtBarrelOverlay(
                enabled: crtOn,
                child: ImpactChromaticOverlay(
                  impact: impact,
                  child: KuwaharaPainterlyOverlay(
                    enabled: crtOn,
                    child: RuleTransitionMask(
                      progress: impact,
                      ruleKind: 1,
                      child: _InitCounter(onInit: () => childInitCount += 1),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
    expect(childInitCount, 1);

    outerSetState(() {
      crtOn = true;
      impact = 0.85;
    });
    await tester.pump();
    expect(childInitCount, 1);

    outerSetState(() {
      crtOn = false;
      impact = 0.0;
    });
    await tester.pump();
    expect(childInitCount, 1);
  });

  testWidgets('ShaderKitTheme.of and ShaderKitTheme.maybeOf resolve ancestor palette', (
    tester,
  ) async {
    final ShaderKitPalette custom = ShaderKitPalette.fromColorStyle(
      UiColorStyleId.warmEditorial,
      polarity: UiColorPolarity.light,
      seedHue: 28,
    );
    ShaderKitPalette? withoutTheme;
    ShaderKitPalette? withThemeOf;
    ShaderKitPalette? withThemeMaybeOf;

    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Builder(
          builder: (BuildContext ctx) {
            withoutTheme = ShaderKitTheme.maybeOf(ctx);
            return ShaderKitTheme(
              palette: custom,
              child: Builder(
                builder: (BuildContext inner) {
                  withThemeOf = ShaderKitTheme.of(inner);
                  withThemeMaybeOf = ShaderKitTheme.maybeOf(inner);
                  return const SizedBox.shrink();
                },
              ),
            );
          },
        ),
      ),
    );

    expect(withoutTheme, isNull);
    expect(withThemeOf, same(custom));
    expect(withThemeMaybeOf, same(custom));
  });

  testWidgets('all 15 theme-parameterized shaders compile and paint cleanly under dark obsidianGold', (
    tester,
  ) async {
    const List<ShaderId> modifiedIds = <ShaderId>[
      ShaderId.anisotropicMetal,
      ShaderId.voronoiCrystal,
      ShaderId.thinFilmIridescence,
      ShaderId.auroraGlass,
      ShaderId.micaGrain,
      ShaderId.frostedAcrylic,
      ShaderId.blueprintGrid,
      ShaderId.halftoneDither,
      ShaderId.sdfSoftShadow,
      ShaderId.specularBorder,
      ShaderId.recessedWell,
      ShaderId.conicBeamBorder,
      ShaderId.perimeterSweepBorder,
      ShaderId.squircleShadow,
      ShaderId.metaballFluid,
    ];

    final ShaderController ctrl = ShaderController(animationsEnabled: false);
    addTearDown(ctrl.dispose);
    await tester.runAsync(() => ctrl.load(ids: modifiedIds));

    for (final id in modifiedIds) {
      expect(
        ctrl.program(id),
        isNotNull,
        reason: 'GLSL shader failed to compile: ${id.assetPath}',
      );
    }

    final ShaderKitPalette obsidian = ShaderKitPalette.fromColorStyle(
      UiColorStyleId.obsidianGold,
      polarity: UiColorPolarity.dark,
    );
    final GlobalKey boundaryKey = GlobalKey();

    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: RepaintBoundary(
          key: boundaryKey,
          child: ShaderKitTheme(
            palette: obsidian,
            child: ShaderScope(
              controller: ctrl,
              child: SizedBox(
                width: 800,
                height: 600,
                child: Stack(
                  children: [
                    const Positioned.fill(
                      child: MicaAmbientBackground(animate: false),
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        const AnisotropicBrushedMetal(child: Text('Metal')),
                        const VoronoiCrystalSurface(child: Text('Voronoi')),
                        const ThinFilmIridescenceCard(child: Text('ThinFilm')),
                        const AuroraGlassSurface(animate: false, child: Text('Aurora')),
                        const FrostedAcrylicSurface(child: Text('Frosted')),
                        const ProceduralBlueprintGrid(child: Text('Blueprint')),
                        const HalftoneDitherSurface(child: Text('Halftone')),
                        const SdfSoftShadowStage(child: Text('SoftShadow')),
                        const SpecularSurfaceCard(child: Text('Specular')),
                        const RecessedWellSurface(child: Text('Well')),
                        const ConicBeamBorder(child: Text('Conic')),
                        const PerimeterSweepBorder(child: Text('Sweep')),
                        const SquircleOpticalShadow(child: Text('Squircle')),
                        MetaballFluidSwitch(value: true, onChanged: (_) {}),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.runAsync(() async {
      final RenderRepaintBoundary boundary =
          boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 1.0);
      image.dispose();
    });
    expect(tester.takeException(), isNull);
  });

  testWidgets('SdfTextSurface bakes Signed JFA+1 shaders cleanly and falls back for small text', (
    tester,
  ) async {
    final ShaderController ctrl = ShaderController(animationsEnabled: false);
    addTearDown(ctrl.dispose);
    await tester.runAsync(() => ctrl.load(ids: ShaderId.typography));

    for (final id in ShaderId.typography) {
      expect(ctrl.program(id), isNotNull, reason: 'Failed to compile ${id.assetPath}');
    }

    final GlobalKey boundaryKey = GlobalKey();
    final ShaderKitPalette obsidian = ShaderKitPalette.fromColorStyle(
      UiColorStyleId.obsidianGold,
      polarity: UiColorPolarity.dark,
    );

    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: RepaintBoundary(
          key: boundaryKey,
          child: ShaderKitTheme(
            palette: obsidian,
            child: ShaderScope(
              controller: ctrl,
              child: const Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SdfTextSurface(
                      '黑金钟表收藏盒',
                      preset: SdfTextPreset.horologyGold,
                      style: TextStyle(fontSize: 32, fontWeight: FontWeight.w700),
                    ),
                    SdfTextSurface(
                      'Letterpress',
                      preset: SdfTextPreset.letterpressDeboss,
                      style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
                    ),
                    SdfTextSurface(
                      'Neon HUD',
                      preset: SdfTextPreset.neonBloom,
                      style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
                    ),
                    SdfTextSurface(
                      'Sticker',
                      preset: SdfTextPreset.stickerOutline,
                      style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
                    ),
                    SdfTextSurface(
                      'Clay',
                      preset: SdfTextPreset.clayEmboss,
                      style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
                    ),
                    SdfTextSurface(
                      'Riso Print',
                      preset: SdfTextPreset.risoPrint,
                      style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
                    ),
                    SdfTextSurface(
                      'Small Fallback',
                      preset: SdfTextPreset.horologyGold,
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.runAsync(() async {
      final RenderRepaintBoundary boundary =
          boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 1.0);
      image.dispose();
    });
    expect(find.text('Small Fallback'), findsOneWidget);
    expect(find.byType(SdfTextSurface), findsNWidgets(7));
    expect(tester.takeException(), isNull);
  });

  testWidgets('refactored SDF stage & FX shaders compile and paint cleanly in dark and light themes', (
    tester,
  ) async {
    final ShaderController ctrl = ShaderController(animationsEnabled: false);
    addTearDown(ctrl.dispose);
    await tester.runAsync(() => ctrl.load(ids: const <ShaderId>{
          ShaderId.sdfSoftShadow,
          ShaderId.sdfAmbientOcclusion,
          ShaderId.sdfNormalRim,
          ShaderId.sdfVolumetricRays,
          ShaderId.sdfCausticsRefract,
          ShaderId.sdfGlobalIllumination,
          ShaderId.hologramGlitch,
          ShaderId.shockwaveRipple,
          ShaderId.celShadedSurface,
        }));

    for (final palette in <ShaderKitPalette>[
      ShaderKitPalette.fromColorStyle(UiColorStyleId.obsidianGold, polarity: UiColorPolarity.dark),
      ShaderKitPalette.fromColorStyle(UiColorStyleId.warmEditorial, polarity: UiColorPolarity.light),
    ]) {
      final boundaryKey = GlobalKey();
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: RepaintBoundary(
            key: boundaryKey,
            child: ShaderKitTheme(
              palette: palette,
              child: ShaderScope(
                controller: ctrl,
                child: const SizedBox(
                  width: 420,
                  height: 700,
                  child: Column(
                    children: [
                      SdfSoftShadowStage(child: Text('SoftShadow')),
                      SdfAmbientOcclusionSurface(child: Text('AO')),
                      SdfNormalRimStage(child: Text('NormalRim')),
                      SdfVolumetricLightBanner(child: Text('Rays')),
                      SdfCausticsRefractSurface(child: Text('Caustics')),
                      SdfGlobalIllumination2D(child: Text('GI2D')),
                      CelShadedSurface(child: Text('Cel')),
                      HologramGlitchWrapper(enabled: true, child: Text('Glitch')),
                      ShockwaveRipple(previewProgress: 0.4, child: Text('Wave')),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.runAsync(() async {
        final RenderRepaintBoundary boundary =
            boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await boundary.toImage(pixelRatio: 1.0);
        image.dispose();
      });
      expect(tester.takeException(), isNull);
    }
  });
}

class _InitCounter extends StatefulWidget {
  const _InitCounter({required this.onInit});
  final VoidCallback onInit;

  @override
  State<_InitCounter> createState() => _InitCounterState();
}

class _InitCounterState extends State<_InitCounter> {
  @override
  void initState() {
    super.initState();
    widget.onInit();
  }

  @override
  Widget build(BuildContext context) => const Text('KeptAlive');
}
