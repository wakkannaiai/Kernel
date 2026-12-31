import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_fluent_studio_kit/flutter_fluent_studio_kit.dart';
import 'package:flutter_game_ui_kit/flutter_game_ui_kit.dart';
import 'package:flutter_shader_kit/flutter_shader_kit.dart';
import 'package:flutter_svg_kit/flutter_svg_kit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('GameStudioSkin mounts all 4 themes with real Fluent Studio controls', (
    tester,
  ) async {
    int hoverCount = 0;
    bool switchVal = true;

    for (final theme in GameVisualTheme.values) {
      final cfg = GameThemeConfig.of(theme);
      final skin = GameStudioSkin(config: cfg);
      expect(skin.defaultShape, cfg.shape);

      await tester.pumpWidget(
        GameJuiceScope(
          callbacks: GameJuiceCallbacks(onHoverTick: () => hoverCount += 1),
          child: StudioSkinScope(
            skin: skin,
            child: FluentApp(
              theme: FluentThemeData(
                brightness: cfg.palette.isDark ? Brightness.dark : Brightness.light,
              ),
              home: ScaffoldPage(
                content: SingleChildScrollView(
                  child: Column(
                    children: [
                      StudioCard(
                        cornerOrnament: true,
                        child: Text('Card-${theme.name}'),
                      ),
                      const StudioDivider(),
                      StudioButton(onPressed: () {}, child: const Text('Btn')),
                      StudioFilledButton(onPressed: () {}, child: const Text('Primary')),
                      StudioToggleSwitch(
                        checked: switchVal,
                        onChanged: (v) => switchVal = v,
                      ),
                      const StudioCheckbox(checked: true, onChanged: null),
                      RadioGroup<String>(
                        groupValue: 'x',
                        onChanged: (_) {},
                        child: const StudioRadioButton<String>(value: 'x'),
                      ),
                      const StudioWell(child: Text('Well')),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Card-${theme.name}'), findsOneWidget);
      expect(find.text('Primary'), findsOneWidget);
    }
    expect(hoverCount, greaterThanOrEqualTo(0));
  });

  testWidgets('mounts all 5 NineSliceGameFrame styles, HUD widgets, and gacha showcase', (
    tester,
  ) async {
    final shakeCtrl = GameShakeController();
    final combatCtrl = CombatTextController();
    addTearDown(shakeCtrl.dispose);
    addTearDown(combatCtrl.dispose);

    final cfg = GameThemeConfig.of(GameVisualTheme.cosmicGacha);
    String? chosen;

    await tester.pumpWidget(
      FluentApp(
        theme: FluentThemeData.dark(),
        home: ScaffoldPage(
          content: FloatingCombatTextOverlay(
            controller: combatCtrl,
            child: GameMicroShake(
              controller: shakeCtrl,
              child: ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  Wrap(
                    spacing: 6,
                    children: GameFrameStyle.values.map((s) {
                      return NineSliceGameFrame(
                        style: s,
                        fillColor: cfg.palette.surface,
                        borderColor: cfg.palette.border,
                        accentColor: cfg.palette.accent,
                        padding: const EdgeInsets.all(8),
                        child: Text(s.name),
                      );
                    }).toList(),
                  ),
                  GameResourceBar(
                    label: 'HP',
                    current: 720,
                    max: 1000,
                    shield: 150,
                    fillColor: cfg.palette.positive,
                  ),
                  GameSkillSlot(
                    icon: kGameSvgIcons.first,
                    label: 'Slash',
                    keybind: 'Q',
                    cooldownSeconds: 2.0,
                    accentColor: cfg.palette.accent,
                    surfaceColor: cfg.palette.surface,
                    borderColor: cfg.palette.border,
                    inkColor: cfg.palette.ink,
                  ),
                  GameActionTimeline(
                    config: cfg,
                    units: const [
                      TimelineUnit(
                        id: 'u1',
                        name: 'Astraea',
                        roleTag: 'DPS',
                        av: 0,
                        color: Color(0xFFF5C451),
                      ),
                      TimelineUnit(
                        id: 'u2',
                        name: 'Riko',
                        roleTag: 'SUP',
                        av: 18,
                        color: Color(0xFF67E8F9),
                      ),
                    ],
                  ),
                  GameDialogueBox(
                    config: cfg,
                    speakerName: 'Star',
                    speakerRole: 'Nav',
                    text: 'Ready to launch.',
                    choices: const ['Confirm'],
                    onChoiceSelected: (c) => chosen = c,
                  ),
                  GachaRevealShowcase(config: cfg),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('tacticalChamfer'), findsOneWidget);
    expect(find.text('retroPixelBevel'), findsOneWidget);
    expect(find.text('HP'), findsOneWidget);
    expect(find.text('Slash'), findsOneWidget);
    expect(find.text('Astraea'), findsOneWidget);

    await tester.ensureVisible(find.text('> Confirm'));
    await tester.tap(find.text('> Confirm'));
    await tester.pump();
    expect(chosen, 'Confirm');

    await tester.ensureVisible(find.text('十连模拟'));
    await tester.tap(find.text('十连模拟'));
    await tester.pump(const Duration(milliseconds: 1200));
    expect(find.byKey(const Key('gacha-ten-pull-strip')), findsOneWidget);
    expect(find.text('SSR'), findsWidgets);
  });

  testWidgets('mounts NameplateTabFrame and GachaCardFrame across all tiers and archetypes', (
    tester,
  ) async {
    final ShaderController shaderCtrl = ShaderController(animationsEnabled: false);
    addTearDown(shaderCtrl.dispose);
    int taps = 0;

    final List<GachaFrameArchetype> archetypes = GachaFrameArchetype.values;
    expect(GachaCardRarityTier.fromRarity(GachaRarity.r), GachaCardRarityTier.r);
    expect(GachaCardRarityTier.fromRarity(GachaRarity.sr), GachaCardRarityTier.sr);
    expect(GachaCardRarityTier.fromRarity(GachaRarity.ssr), GachaCardRarityTier.ssr);

    await tester.pumpWidget(
      FluentApp(
        theme: FluentThemeData.dark(),
        home: ShaderKitTheme(
          palette: ShaderKitPalette.dark,
          child: ShaderScope(
            controller: shaderCtrl,
            child: ScaffoldPage(
              content: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                  const NameplateTabFrame(
                    fillColor: Color(0xFF1A2233),
                    borderColor: Color(0xFFF5C451),
                    accentStripeColor: Color(0xFF67E8F9),
                    shadowColor: Color(0x66000000),
                    keepChildUpright: true,
                    child: Text('UprightName'),
                  ),
                  const SizedBox(height: 8),
                  const NameplateTabFrame(
                    fillColor: Color(0xFF1A2233),
                    borderColor: Color(0xFFD8F73B),
                    keepChildUpright: false,
                    child: Text('SkewTag'),
                  ),
                  const SizedBox(height: 12),
                  ...GachaCardRarityTier.values.map((tier) {
                    final GachaFrameArchetype arch = archetypes[tier.index % archetypes.length];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: GachaCardFrame(
                        key: ValueKey('gacha-card-${tier.name}'),
                        rarity: tier,
                        archetype: arch,
                        title: 'Unit ${tier.code}',
                        subtitle: arch.name,
                        background: const SizedBox(height: 60, child: ColoredBox(color: Color(0xFF182235))),
                        clippedPortrait: const SizedBox(height: 60, child: Center(child: Text('Art'))),
                        overflowPortrait: tier == GachaCardRarityTier.ur
                            ? const SizedBox(height: 24, child: Center(child: Text('PopOut')))
                            : null,
                        footerContent: Text('MatteFooter-${tier.name}'),
                        onTap: tier == GachaCardRarityTier.ssr ? () => taps += 1 : null,
                      ),
                    );
                  }),
                  const GachaCardFrame(
                    rarity: GachaCardRarityTier.sr,
                    archetype: GachaFrameArchetype.academicPop,
                    nameplateTab: Text('CustomTab'),
                    footerContent: Text('AcademicFooter'),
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

    expect(find.text('UprightName'), findsOneWidget);
    expect(find.text('SkewTag'), findsOneWidget);
    expect(find.text('PopOut'), findsOneWidget);
    expect(find.text('CustomTab'), findsOneWidget);
    expect(find.text('AcademicFooter'), findsOneWidget);
    for (final tier in GachaCardRarityTier.values) {
      expect(find.text('MatteFooter-${tier.name}'), findsOneWidget);
    }

    await tester.ensureVisible(find.byKey(const ValueKey('gacha-card-ssr')));
    await tester.tap(find.byKey(const ValueKey('gacha-card-ssr')));
    await tester.pump();
    expect(taps, 1);
  });

  testWidgets('GameHudSafeStage adapts side rails and preserves bottom-right CTA', (
    tester,
  ) async {
    int ctaTaps = 0;

    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: SizedBox(
            width: 900,
            height: 500,
            child: GameHudSafeStage(
              respectSystemSafeArea: false,
              hideSideRailsOnCompact: true,
              stage: const ColoredBox(color: Color(0xFF101522), child: Center(child: Text('StageHero'))),
              topBar: const Text('TopStatus'),
              leftRail: const Text('LeftRail'),
              rightRail: const Text('RightRail'),
              bottomLeftOverlay: const Text('BannerInfo'),
              primaryCta: GestureDetector(
                onTap: () => ctaTaps += 1,
                child: const Text('StartCTA'),
              ),
            ),
          ),
        ),
      ),
    );
    expect(find.text('StageHero'), findsOneWidget);
    expect(find.text('TopStatus'), findsOneWidget);
    expect(find.text('LeftRail'), findsOneWidget);
    expect(find.text('RightRail'), findsOneWidget);
    expect(find.text('BannerInfo'), findsOneWidget);
    expect(find.text('StartCTA'), findsOneWidget);

    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: SizedBox(
            width: 480,
            height: 600,
            child: GameHudSafeStage(
              respectSystemSafeArea: false,
              hideSideRailsOnCompact: true,
              stage: const ColoredBox(color: Color(0xFF101522), child: Center(child: Text('StageHero'))),
              topBar: const Text('TopStatus'),
              leftRail: const Text('LeftRail'),
              rightRail: const Text('RightRail'),
              bottomLeftOverlay: const Text('BannerInfo'),
              primaryCta: GestureDetector(
                onTap: () => ctaTaps += 1,
                child: const Text('StartCTA'),
              ),
            ),
          ),
        ),
      ),
    );
    expect(find.text('StageHero'), findsOneWidget);
    expect(find.text('LeftRail'), findsNothing);
    expect(find.text('RightRail'), findsNothing);
    await tester.tap(find.text('StartCTA'));
    expect(ctaTaps, 1);
  });
}
