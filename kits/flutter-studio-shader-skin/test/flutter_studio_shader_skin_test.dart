import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_fluent_studio_kit/flutter_fluent_studio_kit.dart';
import 'package:flutter_shader_kit/flutter_shader_kit.dart';
import 'package:flutter_studio_shader_skin/flutter_studio_shader_skin.dart';
import 'package:flutter_svg_kit/flutter_svg_kit.dart';
import 'package:flutter_texture_kit/flutter_texture_kit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

void main() {
  testWidgets('ShaderStudioSkin implements StudioSkin and keeps toggle single-fire', (
    tester,
  ) async {
    final shaderCtrl = ShaderController(animationsEnabled: false);
    final svgCtrl = SvgFoilShaderController();
    addTearDown(shaderCtrl.dispose);
    addTearDown(svgCtrl.dispose);

    final StudioSkin skin = const ShaderStudioSkin(
      palette: StudioSkinPalette.dark,
      cardSurfaceStyle: 2,
      svgFinish: SvgMaterialFinish.goldFoil,
    );

    int toggleCalls = 0;
    bool switchVal = false;

    await tester.pumpWidget(
      ShaderKitTheme(
        palette: ShaderKitPalette.dark,
        child: ShaderScope(
          controller: shaderCtrl,
          child: SvgFoilShaderScope(
            controller: svgCtrl,
            child: StudioSkinScope(
              skin: skin,
              child: FluentApp(
                theme: FluentThemeData.dark(),
                home: StatefulBuilder(
                  builder: (_, setState) => ScaffoldPage(
                    content: Column(
                      children: [
                        StudioChromeBar(
                          child: Row(
                            children: [
                              StudioButton(onPressed: () {}, child: const Text('Btn')),
                              StudioFilledButton(onPressed: () {}, child: const Text('CTA')),
                              StudioOutlinedButton(onPressed: () {}, child: const Text('Out')),
                              StudioIconButton(icon: const Icon(LucideIcons.star), onPressed: () {}),
                            ],
                          ),
                        ),
                        const StudioDivider(ornamentIndex: 0),
                        StudioCard(
                          cornerOrnament: true,
                          child: StudioWell(
                            child: StudioToggleSwitch(
                              checked: switchVal,
                              content: const Text('Switch'),
                              onChanged: (v) {
                                toggleCalls += 1;
                                setState(() => switchVal = v);
                              },
                            ),
                          ),
                        ),
                        const StudioInfoBar(title: Text('Warn'), severity: InfoBarSeverity.warning),
                        const StudioCheckbox(checked: true, onChanged: null),
                        const StudioProgressBar(value: 50),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Switch'));
    await tester.pumpAndSettle();
    expect(toggleCalls, 1);
    expect(switchVal, isTrue);
  });

  testWidgets('ShaderStudioSkin respects StudioSurfaceMaterialConfig per-slot toggles', (
    tester,
  ) async {
    final shaderCtrl = ShaderController(animationsEnabled: false);
    addTearDown(shaderCtrl.dispose);

    const skin = ShaderStudioSkin(
      palette: StudioSkinPalette.light,
      materials: StudioSurfaceMaterialConfig(
        shaderInputs: false,
        shaderWells: false,
        shaderControls: false,
      ),
    );

    await tester.pumpWidget(
      ShaderKitTheme(
        palette: ShaderKitPalette.light,
        child: ShaderScope(
          controller: shaderCtrl,
          child: StudioSkinScope(
            skin: skin,
            child: const FluentApp(
              home: ScaffoldPage(
                content: Column(
                  children: [
                    StudioCard(child: Text('Card')),
                    StudioWell(child: Text('Well')),
                    StudioTextBox(placeholder: 'Input'),
                    StudioFilledButton(onPressed: null, child: Text('Go')),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(RecessedWellSurface), findsNothing);
    expect(find.byType(StudioTextBox), findsOneWidget);
    expect(find.byType(StudioCard), findsOneWidget);
    expect(find.byType(StudioFilledButton), findsOneWidget);
  });

  testWidgets('ShaderStudioSkin layers TactileTextureBackdrop on cards when textureCards is enabled', (
    tester,
  ) async {
    final shaderCtrl = ShaderController(animationsEnabled: false);
    final textureCtrl = TextureKitController();
    addTearDown(shaderCtrl.dispose);
    addTearDown(textureCtrl.dispose);

    const skin = ShaderStudioSkin(
      palette: StudioSkinPalette.light,
      materials: StudioSurfaceMaterialConfig(
        shaderCards: true,
        textureCards: true,
        defaultSurfaceTexture: StudioSurfaceTextureSpec(patternId: 'washi_paper', strength: 0.04),
      ),
    );

    await tester.pumpWidget(
      ShaderKitTheme(
        palette: ShaderKitPalette.light,
        child: ShaderScope(
          controller: shaderCtrl,
          child: TextureKitScope(
            controller: textureCtrl,
            child: StudioSkinScope(
              skin: skin,
              child: const FluentApp(
                home: ScaffoldPage(
                  content: StudioFlyoutContent(child: Text('TexturedFlyout')),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(
      find.descendant(
        of: find.byType(StudioFlyoutContent),
        matching: find.byType(TactileTextureBackdrop),
      ),
      findsOneWidget,
    );
  });

  testWidgets('ShaderStudioSkin dispatches all 14 art styles to authentic card surfaces', (
    tester,
  ) async {
    final shaderCtrl = ShaderController(animationsEnabled: false);
    final textureCtrl = TextureKitController();
    final svgCtrl = SvgFoilShaderController();
    addTearDown(shaderCtrl.dispose);
    addTearDown(textureCtrl.dispose);
    addTearDown(svgCtrl.dispose);

    final styleExpectations = <String, Type>{
      'swiss_fluent': SpecularSurfaceCard,
      'editorial_paper': SdfSoftShadowStage,
      'spatial_glass': SpecularSurfaceCard,
      'tactile_clay': ClaySoftEmbossSurface,
      'neobrutalist_riso': RisoMisregisterCard,
      'luxury_horology': AnisotropicBrushedMetal,
      'cyber_tactical': SpecularSurfaceCard,
      'retro_pixel': PixelBevelSurface,
      'anime_cel': CelShadedSurface,
      'watercolor_storybook': SemiImpastoSurface,
      'washi_ink_wash': SumieInkBleedSurface,
      'dark_fantasy_gothic': CarvedStoneRuneSurface,
      'steampunk_artisan': PatinaBrassBevelCard,
      'hand_drawn_sketch': WobblyInkContourCard,
    };

    for (final entry in styleExpectations.entries) {
      final skin = ShaderStudioSkin(
        palette: StudioSkinPalette.light,
        artStyle: entry.key,
        materials: const StudioSurfaceMaterialConfig(shaderCards: true),
      );
      await tester.pumpWidget(
        ShaderKitTheme(
          palette: ShaderKitPalette.light,
          child: ShaderScope(
            controller: shaderCtrl,
            child: SvgFoilShaderScope(
              controller: svgCtrl,
              child: TextureKitScope(
                controller: textureCtrl,
                child: StudioSkinScope(
                  skin: skin,
                  child: const FluentApp(
                    home: ScaffoldPage(
                      content: StudioCard(child: Text('Styled')),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(
        find.byType(entry.value),
        findsOneWidget,
        reason: 'artStyle=${entry.key} should dispatch ${entry.value}',
      );
    }
  });

  testWidgets('KernelNode IMaterial & StudioCard(material:) dispatch IShader, multi-slot ITexture, and physical props', (
    tester,
  ) async {
    final shaderCtrl = ShaderController(animationsEnabled: false);
    final textureCtrl = TextureKitController();
    final svgCtrl = SvgFoilShaderController();
    addTearDown(shaderCtrl.dispose);
    addTearDown(textureCtrl.dispose);
    addTearDown(svgCtrl.dispose);

    final mat = KernelMaterial(
      id: 'hero_mat',
      shader: KernelShader(shaderId: 'clay_soft_emboss'),
      textures: <KernelMaterialTextureSlotKind, ITexture>{
        KernelMaterialTextureSlotKind.surface: KernelTexture(textureId: 'washi_paper', strength: 0.04),
        KernelMaterialTextureSlotKind.normal: KernelTexture(textureId: 'mineral_plaster', strength: 0.05),
        KernelMaterialTextureSlotKind.ornament: KernelTexture(textureId: kCornerOrnaments[0].id, opacity: 0.8),
      },
      properties: KernelMaterialProperties(
        surfaceRole: KernelMaterialSurfaceRole.card,
        svgFinish: 'goldFoil',
      ),
    );
    expect(resolveStudioSurfaceTexture(mat)?.useRelief, isTrue);

    const skin = ShaderStudioSkin(
      palette: StudioSkinPalette.light,
      materials: StudioSurfaceMaterialConfig(shaderCards: true, textureCards: true),
    );

    Widget wrap(Widget child) => ShaderKitTheme(
          palette: ShaderKitPalette.light,
          child: ShaderScope(
            controller: shaderCtrl,
            child: SvgFoilShaderScope(
              controller: svgCtrl,
              child: TextureKitScope(
                controller: textureCtrl,
                child: StudioSkinScope(
                  skin: skin,
                  child: FluentApp(home: ScaffoldPage(content: child)),
                ),
              ),
            ),
          ),
        );

    await tester.pumpWidget(
      wrap(KernelNode(id: 'mat_card', material: mat, child: const Text('Rich'))),
    );
    await tester.pump();
    expect(find.byType(ClaySoftEmbossSurface), findsOneWidget);
    expect(find.byType(TactileTextureBackdrop), findsOneWidget);
    expect(find.byType(CornerOrnamentFrame), findsOneWidget);
    final frame = tester.widget<CornerOrnamentFrame>(find.byType(CornerOrnamentFrame));
    expect(frame.finish, SvgMaterialFinish.goldFoil);

    // Live IShader swap updates surface widget in place.
    mat.setShader(KernelShader(shaderId: 'riso_misregister_card'));
    await tester.pump();
    expect(find.byType(RisoMisregisterCard), findsOneWidget);

    // Setting shaderId to 'flat' removes craft shader widget cleanly.
    mat.setShader(KernelShader(shaderId: 'flat'));
    await tester.pump();
    expect(find.byType(RisoMisregisterCard), findsNothing);
    expect(find.byType(ClaySoftEmbossSurface), findsNothing);

    // Physical properties: metallic -> AnisotropicBrushedMetal; blurSigma + glowIntensity -> BackdropFilter + BoxShadow.
    final physMat = KernelMaterial(
      id: 'phys_mat',
      properties: KernelMaterialProperties(
        surfaceRole: KernelMaterialSurfaceRole.card,
        metallic: 0.85,
        blurSigma: 10,
        glowIntensity: 0.7,
      ),
    );
    await tester.pumpWidget(wrap(StudioCard(material: physMat, child: const Text('Metallic'))));
    await tester.pump();
    expect(find.byType(AnisotropicBrushedMetal), findsOneWidget);
    expect(find.byType(BackdropFilter), findsOneWidget);
  });

  testWidgets('StudioSurfaceBadge uses lightweight path across heavy art styles',
      (tester) async {
    final shaderCtrl = ShaderController(animationsEnabled: false);
    final textureCtrl = TextureKitController(animationsEnabled: false);
    final svgCtrl = SvgFoilShaderController();
    addTearDown(shaderCtrl.dispose);
    addTearDown(textureCtrl.dispose);
    addTearDown(svgCtrl.dispose);

    Widget wrap(String artStyle, ShaderKitPalette sp, StudioSkinPalette sk, Widget child) =>
        ShaderKitTheme(
          palette: sp,
          child: ShaderScope(
            controller: shaderCtrl,
            child: SvgFoilShaderScope(
              controller: svgCtrl,
              child: TextureKitScope(
                controller: textureCtrl,
                child: StudioSkinScope(
                  skin: ShaderStudioSkin(
                    palette: sk,
                    artStyle: artStyle,
                    materials: const StudioSurfaceMaterialConfig(
                      shaderCards: true,
                      textureCards: true,
                      defaultSurfaceTexture: StudioSurfaceTextureSpec(
                        patternId: 'pebble_leather',
                        strength: 0.05,
                        useRelief: true,
                      ),
                    ),
                  ),
                  child: FluentApp(home: ScaffoldPage(content: child)),
                ),
              ),
            ),
          ),
        );

    final badge = const StudioSurfaceBadge(child: Text('Tag'));

    await tester.pumpWidget(wrap('spatial_glass', ShaderKitPalette.dark, StudioSkinPalette.dark, badge));
    await tester.pump();
    expect(find.byType(BackdropFilter), findsNothing);
    expect(find.byType(FrostedAcrylicSurface), findsNothing);
    expect(find.byType(SpecularSurfaceCard), findsNothing);

    await tester.pumpWidget(wrap('luxury_horology', ShaderKitPalette.dark, StudioSkinPalette.dark, badge));
    await tester.pump();
    expect(find.byType(AnisotropicBrushedMetal), findsNothing);
    expect(find.byType(TactileTextureBackdrop), findsNothing);

    await tester.pumpWidget(wrap('tactile_clay', ShaderKitPalette.light, StudioSkinPalette.light, badge));
    await tester.pump();
    expect(find.byType(ClaySoftEmbossSurface), findsNothing);

    await tester.pumpWidget(wrap('neobrutalist_riso', ShaderKitPalette.light, StudioSkinPalette.light, badge));
    await tester.pump();
    expect(find.byType(RisoMisregisterCard), findsNothing);

    await tester.pumpWidget(wrap('cyber_tactical', ShaderKitPalette.dark, StudioSkinPalette.dark, badge));
    await tester.pump();
    expect(find.byType(SpecularSurfaceCard), findsNothing);
  });

  testWidgets('spatial_glass zero-FBO default, swiss_fluent dark style, color forwarding & defaultMaterial cascade',
      (tester) async {
    final shaderCtrl = ShaderController(animationsEnabled: false);
    final textureCtrl = TextureKitController(animationsEnabled: false);
    final svgCtrl = SvgFoilShaderController();
    addTearDown(shaderCtrl.dispose);
    addTearDown(textureCtrl.dispose);
    addTearDown(svgCtrl.dispose);

    Widget wrap({
      required String artStyle,
      required ShaderKitPalette sp,
      required StudioSkinPalette sk,
      int cardSurfaceStyle = 1,
      IMaterial? defaultMaterial,
      required Widget child,
    }) =>
        ShaderKitTheme(
          palette: sp,
          child: ShaderScope(
            controller: shaderCtrl,
            child: SvgFoilShaderScope(
              controller: svgCtrl,
              child: TextureKitScope(
                controller: textureCtrl,
                child: StudioSkinScope(
                  skin: ShaderStudioSkin(
                    palette: sk,
                    artStyle: artStyle,
                    cardSurfaceStyle: cardSurfaceStyle,
                    defaultMaterial: defaultMaterial,
                    materials: const StudioSurfaceMaterialConfig(
                      shaderCards: true,
                      textureCards: false,
                    ),
                  ),
                  child: FluentApp(home: ScaffoldPage(content: child)),
                ),
              ),
            ),
          ),
        );

    // 1. spatial_glass default StudioCard stays zero-FBO optical glass; explicit glassBanner/frosted opts into blur.
    await tester.pumpWidget(
      wrap(
        artStyle: 'spatial_glass',
        sp: ShaderKitPalette.dark,
        sk: StudioSkinPalette.dark,
        child: const StudioCard(child: Text('GlassCard')),
      ),
    );
    await tester.pump();
    expect(find.byType(BackdropFilter), findsNothing);
    expect(find.byType(SpecularSurfaceCard), findsOneWidget);

    final frostedMat = KernelMaterial(
      id: 'explicit_frosted',
      shader: KernelShader(shaderId: 'frosted_acrylic'),
      properties: KernelMaterialProperties(surfaceRole: KernelMaterialSurfaceRole.card),
    );
    await tester.pumpWidget(
      wrap(
        artStyle: 'spatial_glass',
        sp: ShaderKitPalette.dark,
        sk: StudioSkinPalette.dark,
        child: StudioCard(material: frostedMat, child: const Text('FrostedCard')),
      ),
    );
    await tester.pump();
    expect(find.byType(FrostedAcrylicSurface), findsOneWidget);

    // 2. swiss_fluent dark uses cardSurfaceStyle (2), cyber_tactical uses 3.
    await tester.pumpWidget(
      wrap(
        artStyle: 'swiss_fluent',
        sp: ShaderKitPalette.dark,
        sk: StudioSkinPalette.dark,
        cardSurfaceStyle: 2,
        child: const StudioCard(child: Text('SwissDark')),
      ),
    );
    await tester.pump();
    expect(tester.widget<SpecularSurfaceCard>(find.byType(SpecularSurfaceCard)).surfaceStyle, 2);

    await tester.pumpWidget(
      wrap(
        artStyle: 'cyber_tactical',
        sp: ShaderKitPalette.dark,
        sk: StudioSkinPalette.dark,
        cardSurfaceStyle: 3,
        child: const StudioCard(child: Text('CyberDark')),
      ),
    );
    await tester.pump();
    expect(tester.widget<SpecularSurfaceCard>(find.byType(SpecularSurfaceCard)).surfaceStyle, 3);

    // 3. anime_cel forwards borderColor -> shadowColor; watercolor_storybook forwards accentColor -> bounceColor.
    const customBorder = Color(0xFF334455);
    const customAccent = Color(0xFFAA5577);
    await tester.pumpWidget(
      wrap(
        artStyle: 'anime_cel',
        sp: ShaderKitPalette.light,
        sk: StudioSkinPalette.light,
        child: const StudioCard(borderColor: customBorder, child: Text('Cel')),
      ),
    );
    await tester.pump();
    expect(tester.widget<CelShadedSurface>(find.byType(CelShadedSurface)).shadowColor, customBorder);

    await tester.pumpWidget(
      wrap(
        artStyle: 'watercolor_storybook',
        sp: ShaderKitPalette.light,
        sk: StudioSkinPalette.light,
        child: const StudioCard(accentColor: customAccent, child: Text('Watercolor')),
      ),
    );
    await tester.pump();
    expect(tester.widget<SemiImpastoSurface>(find.byType(SemiImpastoSurface)).bounceColor, customAccent);

    // 4. ShaderStudioSkin.defaultMaterial cascade & override law.
    final pageMat = KernelMaterial(
      id: 'page_clay',
      shader: KernelShader(shaderId: 'clay_soft_emboss'),
    );
    final shaderLessNodeMat = KernelMaterial(
      id: 'card_no_shader',
      properties: KernelMaterialProperties(surfaceRole: KernelMaterialSurfaceRole.card),
    );
    final ownShaderMat = KernelMaterial(
      id: 'own_riso',
      shader: KernelShader(shaderId: 'riso_misregister_card'),
      properties: KernelMaterialProperties(surfaceRole: KernelMaterialSurfaceRole.card),
    );
    final flatOptOutMat = KernelMaterial(
      id: 'flat_opt_out',
      shader: KernelShader(shaderId: 'flat'),
      properties: KernelMaterialProperties(surfaceRole: KernelMaterialSurfaceRole.card),
    );

    await tester.pumpWidget(
      wrap(
        artStyle: 'swiss_fluent',
        sp: ShaderKitPalette.light,
        sk: StudioSkinPalette.light,
        defaultMaterial: pageMat,
        child: Column(
          children: [
            const StudioCard(child: Text('InheritedCard')),
            KernelNode(id: 'node_inherit', material: shaderLessNodeMat, child: const Text('InheritedNode')),
            KernelNode(id: 'node_override', material: ownShaderMat, child: const Text('OwnShader')),
            const StudioCard(ignoreDefaultMaterial: true, child: Text('OptOutCard')),
            KernelNode(id: 'node_flat', material: flatOptOutMat, child: const Text('FlatNode')),
            const StudioSurfaceBadge(child: Text('Badge')),
            const StudioWell(child: Text('Well')),
            KernelNode(
              id: 'pure_layout',
              box: const KernelBox(padding: KernelBoxEdges.all(4)),
              child: const Text('LayoutOnly'),
            ),
          ],
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(ClaySoftEmbossSurface), findsNWidgets(2));
    expect(find.byType(RisoMisregisterCard), findsOneWidget);
  });

  testWidgets('ShaderStudioSkin translucentSurfaces renders frosted glass cards and translucent badges/wells', (
    tester,
  ) async {
    final shaderCtrl = ShaderController(animationsEnabled: false);
    addTearDown(shaderCtrl.dispose);

    Widget wrap({required bool translucent, required Widget child}) => ShaderKitTheme(
          palette: ShaderKitPalette.dark,
          child: ShaderScope(
            controller: shaderCtrl,
            child: StudioSkinScope(
              skin: ShaderStudioSkin(
                palette: StudioSkinPalette.dark,
                translucentSurfaces: translucent,
              ),
              child: FluentApp(
                theme: FluentThemeData.dark(),
                home: ScaffoldPage(content: child),
              ),
            ),
          ),
        );

    await tester.pumpWidget(
      wrap(
        translucent: true,
        child: const Column(
          children: [
            StudioCard(child: Text('GlassCard')),
            StudioSurfaceBadge(child: Text('GlassBadge')),
            StudioWell(child: Text('GlassWell')),
            StudioWell(isInput: true, child: Text('InputWell')),
          ],
        ),
      ),
    );
    await tester.pump();

    expect(
      find.descendant(
        of: find.byType(StudioCard),
        matching: find.byType(BackdropFilter),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(StudioWell),
        matching: find.byType(BackdropFilter),
      ),
      findsNothing,
    );

    final cardContainer = tester.widget<Container>(
      find.descendant(of: find.byType(StudioCard), matching: find.byType(Container)).first,
    );
    final cardColor = (cardContainer.decoration! as BoxDecoration).color!;
    expect(cardColor.a, lessThan(0.70));

    final badgeContainer = tester.widget<Container>(
      find.descendant(of: find.byType(StudioSurfaceBadge), matching: find.byType(Container)).first,
    );
    final badgeColor = (badgeContainer.decoration! as BoxDecoration).color!;
    expect(badgeColor.a, lessThan(0.75));

    final plainWellContainer = tester.widget<Container>(
      find.descendant(of: find.byType(StudioWell).first, matching: find.byType(Container)).first,
    );
    final plainWellColor = (plainWellContainer.decoration! as BoxDecoration).color!;
    expect(plainWellColor.a, lessThan(0.70));

    final inputWellFinder = find.byType(StudioWell).last;
    expect(
      find.descendant(of: inputWellFinder, matching: find.byType(RecessedWellSurface)),
      findsNothing,
    );
    final inputWellContainer = tester.widget<Container>(
      find.descendant(of: inputWellFinder, matching: find.byType(Container)).first,
    );
    final inputWellColor = (inputWellContainer.decoration! as BoxDecoration).color!;
    expect(inputWellColor.a, equals(1.0));

    await tester.pumpWidget(
      wrap(
        translucent: false,
        child: const StudioCard(child: Text('OpaqueCard')),
      ),
    );
    await tester.pump();
    expect(find.byType(BackdropFilter), findsNothing);
  });

  testWidgets('ShaderStudioSkin moodTintedSurfaces and top-level 9-slice frame nesting hierarchy', (
    tester,
  ) async {
    final program = await tester.runAsync(loadNineSliceRecolorProgram);
    expect(program, isNotNull);

    final shaderCtrl = ShaderController(animationsEnabled: false);
    addTearDown(shaderCtrl.dispose);

    const frameCfg = StudioNineSliceFrameConfig(
      assetPath: 'assets/themes/frames/editorial_paper_dark.png',
      slicePx: 136.0,
      topLevelOnly: true,
    );

    await tester.pumpWidget(
      ShaderKitTheme(
        palette: ShaderKitPalette.dark,
        child: ShaderScope(
          controller: shaderCtrl,
          child: StudioSkinScope(
            skin: ShaderStudioSkin(
              palette: StudioSkinPalette.dark,
              translucentSurfaces: true,
              moodTintedSurfaces: true,
              accentSecondary: const Color(0xFF4FD1C5),
              frameBorder: frameCfg,
              frameRecolorProgram: program,
            ),
            child: FluentApp(
              theme: FluentThemeData.dark(),
              home: const ScaffoldPage(
                content: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    StudioCard(
                      child: StudioCard(child: Text('NestedCard')),
                    ),
                    SizedBox(height: 12),
                    SizedBox(
                      width: 240,
                      height: 140,
                      child: StudioWell(child: Text('TopLevelWell')),
                    ),
                    SizedBox(height: 12),
                    StudioWell(isInput: true, child: Text('MoodInput')),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    // Top-level StudioCard and large top-level StudioWell receive 9-slice overlays; nested card does not.
    expect(find.byType(NineSliceRecolorOverlay), findsNWidgets(2));
    expect(
      find.descendant(
        of: find.byType(StudioCard).last,
        matching: find.byType(NineSliceRecolorOverlay),
      ),
      findsNothing,
    );
    // Nested card skips redundant inner BackdropFilter and keeps a 1px hairline border.
    expect(
      find.descendant(
        of: find.byType(StudioCard).last,
        matching: find.byType(BackdropFilter),
      ),
      findsNothing,
    );
    final nestedBox = tester.widget<Container>(
      find.descendant(of: find.byType(StudioCard).last, matching: find.byType(Container)).first,
    );
    expect((nestedBox.decoration! as BoxDecoration).border, isNotNull);

    // Input well uses a translucent mood-tinted gradient instead of an opaque flat block.
    final inputWellFinder = find.byType(StudioWell).last;
    final inputBox = tester.widget<Container>(
      find.descendant(of: inputWellFinder, matching: find.byType(Container)).first,
    );
    final inputGrad = (inputBox.decoration! as BoxDecoration).gradient! as LinearGradient;
    expect(inputGrad.colors.first.a, lessThan(0.85));
  });
}
