# flutter_shader_kit

Framework-agnostic, zero-copyleft Flutter UI shader kit containing **24 self-authored GLSL 460 fragment shaders** across 6 families. Compiled cleanly by `impellerc` for both **Web (CanvasKit SkSL)** and **macOS / iOS / Android (Impeller)**.

## Dependencies & License
- Runtime dependency: `flutter_shaders: ^0.1.5` (**BSD-3-Clause**).
- No dependency on `fluent_ui`, `material_ui`, `fl_chart`, or any native CocoaPods plugin.
- All `.frag` shaders and Dart wrappers in this package are **MIT-licensed** (see `LICENSE`).

## Families (24 Components)
- **A · Procedural Textures (5)**: `mica_grain_canvas`, `voronoi_crystal`, `anisotropic_metal`, `halftone_dither`, `blueprint_grid`
- **B · Physical Materials (4)**: `specular_border`, `thin_film_iridescence`, `subsurface_glow`, `clearcoat_bevel`
- **C · Optical Glass & Refraction (3)**: `aurora_glass`, `liquid_glass_lens` (`sampler2D`), `frosted_acrylic` (`sampler2D`)
- **D · SDF Geometry & Morphing (3)**: `metaball_fluid`, `conic_beam_border`, `squircle_shadow`
- **E · Game VFX Interactions (3)**: `dissolve_burn` (`sampler2D`), `shockwave_ripple` (`sampler2D`), `hologram_glitch` (`sampler2D`)
- **F · 2D SDF Real-Time Lighting (6)**: `sdf_soft_shadow`, `sdf_ambient_occlusion`, `sdf_global_illumination`, `sdf_volumetric_rays`, `sdf_normal_rim`, `sdf_caustics_refract`

## Usage
```dart
final controller = ShaderController(
  packageName: 'flutter_shader_kit', // omit (null) when testing inside this package
);
controller.load();
```
Wrap your app root with `ShaderScope(controller: controller, child: ...)` and optionally customize colors via `ShaderKitTheme(palette: ..., child: ...)`.

## Engineering Rules
- Pure float GLSL 460 (no `fwidth`/`dFdx`/`dFdy`, no bitwise integer ops, no dynamic array indexing).
- Single exit `main()` on all `sampler2D` shaders (Windows Impeller safe).
- `FragmentShader` handles are cached per `State` via `CachedShaderMixin` and disposed only on unmount (never inside `paint()` or `AnimatedSampler` callbacks).
- Premultiplied alpha output (`vec4(rgb * a, a)`) on every translucent/rounded shader.
