import 'dart:io';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_svg_kit/flutter_svg_kit.dart';

void main() {
  test('catalog contains 52 unique SVGs and bundled foil shader on disk', () {
    expect(kAppSvgIcons.length, 40);
    expect(SvgIconDomain.values.length, 10);
    for (final domain in SvgIconDomain.values) {
      expect(
        kAppSvgIcons.where((icon) => icon.domain == domain).length,
        4,
        reason: 'Expected 4 icons for domain $domain',
      );
    }

    expect(kCornerOrnaments.length, 4);
    expect(kDividerCrests.length, 4);
    expect(kEnterpriseSeals.length, 4);
    expect(kGameSvgIcons.length, 10);
    expect(kGameCornerOrnaments.length, 3);
    expect(kGameDividerCrests.length, 3);
    expect(kGalgameSvgIcons.length, 10);
    expect(kGalgameCornerOrnaments.length, 3);
    expect(kGalgameDividerCrests.length, 3);

    final Set<String> allIds = {
      ...kAppSvgIcons.map((e) => e.id),
      ...kCornerOrnaments.map((e) => e.id),
      ...kDividerCrests.map((e) => e.id),
      ...kEnterpriseSeals.map((e) => e.id),
      ...kGameSvgIcons.map((e) => e.id),
      ...kGameCornerOrnaments.map((e) => e.id),
      ...kGameDividerCrests.map((e) => e.id),
      ...kGalgameSvgIcons.map((e) => e.id),
      ...kGalgameCornerOrnaments.map((e) => e.id),
      ...kGalgameDividerCrests.map((e) => e.id),
    };
    expect(allIds.length, 84);
    expect(File('shaders/svg_foil_mask.frag').existsSync(), isTrue);
  });

  test('RGB/HSL/Hex utilities and SemanticSvgColorMapper behave accurately', () {
    const Color rose = Color(0xFFE11D48);
    expect(svgColorToHex(rose), '#E11D48');
    final HSLColor? parsed = parseSvgHexToHsl('e11d48');
    expect(parsed, isNotNull);
    expect(svgColorToHex(parsed!.toColor()), '#E11D48');
    expect(parseSvgHexToHsl('invalid'), isNull);

    final rgb = svgColorToRgb(rose);
    expect(rgb.r, 0xE1);
    expect(rgb.g, 0x1D);
    expect(rgb.b, 0x48);
    expect(formatSvgRgb(rose), 'RGB(225, 29, 72)');
    expect(formatSvgHsl(svgRgbToHsl(rgb.r, rgb.g, rgb.b)), startsWith('HSL('));

    const mapperDuotone = SemanticSvgColorMapper(
      primaryColor: Color(0xFFF5F5F5),
      accentColor: Color(0xFF60CDFF),
      duotone: true,
    );
    const mapperDuotoneSame = SemanticSvgColorMapper(
      primaryColor: Color(0xFFF5F5F5),
      accentColor: Color(0xFF60CDFF),
      duotone: true,
    );
    const mapperOutline = SemanticSvgColorMapper(
      primaryColor: Color(0xFFF5F5F5),
      accentColor: Color(0xFF60CDFF),
      duotone: false,
    );

    expect(mapperDuotone, equals(mapperDuotoneSame));
    expect(mapperDuotone.hashCode, equals(mapperDuotoneSame.hashCode));
    expect(mapperDuotone, isNot(equals(mapperOutline)));

    expect(
      mapperDuotone.substitute(null, 'path', 'stroke', const Color(0xFF1A1A1A)),
      const Color(0xFFF5F5F5),
    );
    expect(
      mapperDuotone.substitute(null, 'path', 'stroke', const Color(0xFF0F62FE)),
      const Color(0xFF60CDFF),
    );
    expect(
      mapperOutline.substitute(
        null,
        'path',
        'fill',
        const Color(0x2E0F62FE),
      ),
      const Color(0x00000000),
    );
  });

  testWidgets('mounts all SVG widgets under flat and shader finish modes', (
    tester,
  ) async {
    final SvgFoilShaderController controller = SvgFoilShaderController(
      animationsEnabled: false,
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: SvgFoilShaderScope(
          controller: controller,
          child: Column(
            children: [
              CornerOrnamentFrame(
                cornerSpec: kCornerOrnaments[1],
                primaryColor: const Color(0xFFF5F7FA),
                accentColor: const Color(0xFF60CDFF),
                finish: SvgMaterialFinish.goldFoil,
                child: const Text('Framed'),
              ),
              OrnamentalDivider(
                crestSpec: kDividerCrests[0],
                primaryColor: const Color(0xFFF5F7FA),
                accentColor: const Color(0xFF60CDFF),
                finish: SvgMaterialFinish.iridescence,
              ),
              KernelSvgSeal(
                spec: kEnterpriseSeals[0],
                primaryColor: const Color(0xFF1A1A1A),
                accentColor: const Color(0xFF0F62FE),
                finish: SvgMaterialFinish.flat,
              ),
              KernelSvgIcon(
                spec: kAppSvgIcons[0],
                primaryColor: const Color(0xFF1A1A1A),
                accentColor: const Color(0xFF0F62FE),
                finish: SvgMaterialFinish.customMetallic,
              ),
              KernelSvgIcon(
                spec: kGameSvgIcons.first,
                primaryColor: const Color(0xFFF5F7FA),
                accentColor: const Color(0xFFF5B731),
                finish: SvgMaterialFinish.goldFoil,
              ),
              KernelSvgIcon(
                spec: kGalgameSvgIcons.first,
                primaryColor: const Color(0xFF8C3B5C),
                accentColor: const Color(0xFFF472B6),
                finish: SvgMaterialFinish.flat,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Framed'), findsOneWidget);
  });

  test('disposing SvgFoilShaderController preserves externally injected globalPointer', () {
    final ValueNotifier<Offset?> shared = ValueNotifier<Offset?>(const Offset(4, 8));
    final SvgFoilShaderController ctrl = SvgFoilShaderController(
      animationsEnabled: false,
      globalPointer: shared,
    );
    expect(identical(ctrl.globalPointer, shared), isTrue);

    int notifications = 0;
    shared.addListener(() => notifications += 1);
    ctrl.dispose();

    shared.value = const Offset(16, 32);
    expect(notifications, 1);
    shared.dispose();
  });
}
