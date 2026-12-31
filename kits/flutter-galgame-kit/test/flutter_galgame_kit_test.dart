import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_fluent_studio_kit/flutter_fluent_studio_kit.dart';
import 'package:flutter_galgame_kit/flutter_galgame_kit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('GalgameSkin, 4 PaintingIdiomSurfaces, and GalgameAdvStage work cleanly', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 960);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final style in GalgameVisualStyle.values) {
      final cfg = GalgameThemeConfig.of(style);
      await tester.pumpWidget(
        StudioSkinScope(
          skin: GalgameSkin(config: cfg),
          child: FluentApp(
            theme: FluentThemeData(
              brightness: cfg.palette.isDark ? Brightness.dark : Brightness.light,
            ),
            home: ScaffoldPage(
              content: SingleChildScrollView(
                child: Column(
                  children: [
                    StudioCard(cornerOrnament: true, child: Text('Gal-${style.name}')),
                    const StudioDivider(),
                    StudioFilledButton(onPressed: () {}, child: const Text('Save')),
                    const StudioCheckbox(checked: true, onChanged: null),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Gal-${style.name}'), findsOneWidget);
    }

    final cfg = GalgameThemeConfig.of(GalgameVisualStyle.yuzusoftPastel);
    await tester.pumpWidget(
      FluentApp(
        home: ScaffoldPage(
          content: ListView(
            children: [
              ...PaintingIdiom.values.map(
                (i) => PaintingIdiomSurface(idiom: i, child: Text(i.label)),
              ),
              GalgameAdvStage(
                config: cfg,
                kuwaharaEnabled: true,
                komorebiEnabled: true,
                nvlMode: false,
                brushRadius: 2.8,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('平涂插画'), findsOneWidget);
    expect(find.text('厚涂油画'), findsOneWidget);

    await tester.ensureVisible(find.text('Log'));
    await tester.pump();
    await tester.tap(find.text('Log'));
    await tester.pump();
    expect(find.text('BACKLOG · 剧情回看'), findsOneWidget);
    await tester.tap(find.text('关闭 [X]'));
    await tester.pump();
    expect(find.text('BACKLOG · 剧情回看'), findsNothing);

    await tester.tap(find.text('Hide'));
    await tester.pump();
    expect(find.text('纯享 CG 模式 · 点击画面恢复 UI'), findsOneWidget);
  });
}
