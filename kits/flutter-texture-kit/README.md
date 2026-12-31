# flutter_texture_kit

Framework-agnostic pure-Flutter background texture & pattern toolkit (MIT). Depends only on the `flutter` SDK and local `flutter_svg_kit` (zero `fluent_ui`, `material_ui`, or native CocoaPods plugins).

## 9 Categories × 23 Patterns (3-Engine Routing)
- **4 Organic 50%-Gray Seamless PNG Tiles** (`assets/textures/`): `washi_paper`, `fine_linen`, `mineral_plaster`, `silk_damask` (processed via `scripts/normalize-textures.mjs` to exact `#808080` mean, `~20.0` std-dev, zero cross-seams).
- **18 Pure-Float GLSL 460 Procedural Patterns** (`shaders/procedural_pattern_engine.frag`): dot matrix, blueprint grid + contours, isometric grid, tactical HUD hatch & ruler, radar reticle, mica grain, aurora diffusion, halftone, geometric micro-symbols, CRT scanlines, pixel glitch, 2×2 twill carbon fiber, Clous de Paris hobnail, fluted glass ribs, Voronoi pebble leather, Seigaiha wave scales, Swiss guilloché, and Risograph ink stipple.
- **1 Pure-Vector SVG Sparse Doodle Wallpaper**: reuses 12 outline icons from `flutter_svg_kit`.

## Orthogonal L0 Ambient Wash & WCAG Guardrails
Every pattern layers cleanly over `AmbientWashMode` (`pure`, `mica`, `aurora`, `vignette`) and pairs with `computeWorstCaseWcagContrast(fg, baseBg, deltaL)` to validate WCAG AA/AAA against texture peaks and valleys.

## Processing Future Nano Banana Tiles
```bash
node scripts/normalize-textures.mjs <id>=<rawImagePath>
```
