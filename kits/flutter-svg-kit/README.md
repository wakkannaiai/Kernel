# flutter_svg_kit

Framework-agnostic pure-Flutter SVG toolkit (MIT) with zero `fluent_ui`, `material_ui`, or native CocoaPods plugin dependencies. Depends only on the `flutter` SDK and `flutter_svg: ^2.6.0`.

## Included Assets (52 Unified-Grid SVGs)
- **40 App Icons** (`24×24`, `2px` safe padding, `1.5px` round stroke) across 10 canonical domains (`navigation`, `actions`, `discovery`, `files`, `communication`, `finance`, `status`, `security`, `time`, `aiDev`)
- **4 Single-Corner Ornament Masters** (`32×32`, mirrored via `Transform.flip` inside `CornerOrnamentFrame`)
- **4 Three-Part Divider Crests** (`48×16`, paired with fluid gradient hairlines inside `OrnamentalDivider`)
- **4 Enterprise Duotone Seals** (`48×48`)

## Semantic Color Tokens & Arbitrary RGB/HSL Helpers
- Primary stroke token: `#1A1A1A`
- Accent / duotone fill token: `#0F62FE` (`fill-opacity="0.18"`, automatically hidden in Outline mode)
- `SemanticSvgColorMapper` implements `substitute`, `==`, and `hashCode`
- Color helpers in `svg_color_utils.dart`: `kSvgHueSpectrumColors`, `svgColorToHex`, `parseSvgHexToHsl`, `svgColorToRgb`, `svgRgbToHsl`, `formatSvgRgb`, `formatSvgHsl`

## Live GLSL `ShaderMask` Material Finishes
Bundled shader: `shaders/svg_foil_mask.frag` (pure-float GLSL 460, zero `sampler2D`, zero `fwidth`, single-exit `main()`).

```dart
final foilController = SvgFoilShaderController();
await foilController.load();

SvgFoilShaderScope(
  controller: foilController,
  child: CornerOrnamentFrame(
    cornerSpec: kCornerOrnaments[1],
    primaryColor: const Color(0xFFF5F7FA),
    accentColor: const Color(0xFF60CDFF),
    finish: SvgMaterialFinish.goldFoil, // flat | goldFoil | iridescence | customMetallic | auroraFoil
    child: const SizedBox(width: 240, height: 120),
  ),
);
```
