#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

// 0,1: uSize | 2,3: uPointer (local px) | 4,5,6: uBaseColor (RGB 0..1)
// 7: uScale (0.5..2.0) | 8: uStrength (Delta-L budget 0..0.24)
// 9: uPatternId (0=Soft Felt Matte, 1=Gold-Fleck Xuan, 2=Warm Wood Grain, 3=Sketch Crosshatch)
// 10: uAmbientMode (0=Pure,1=Mica,2=Aurora,3=Vignette) | 11: uTime (seconds)
uniform vec2 uSize;
uniform vec2 uPointer;
uniform vec3 uBaseColor;
uniform float uScale;
uniform float uStrength;
uniform float uPatternId;
uniform float uAmbientMode;
uniform float uTime;

out vec4 fragColor;

float hash12(vec2 p) {
  vec3 p3 = fract(vec3(p.xyx) * 0.1031);
  p3 += dot(p3, p3.yzx + 33.33);
  return fract((p3.x + p3.y) * p3.z);
}

float ign(vec2 p) {
  return fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715))));
}

float valueNoise(vec2 p) {
  vec2 i = floor(p);
  vec2 f = fract(p);
  vec2 u = f * f * (3.0 - 2.0 * f);
  return mix(
    mix(hash12(i), hash12(i + vec2(1.0, 0.0)), u.x),
    mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), u.x),
    u.y
  );
}

float fbm(vec2 p) {
  float v = 0.0;
  float amp = 0.5;
  for (int i = 0; i < 4; i++) {
    v += valueNoise(p) * amp;
    p = p * 2.03 + vec2(11.3, 19.7);
    amp *= 0.5;
  }
  return v;
}

vec3 applyAmbientWash(vec3 baseCol, vec2 uv, vec2 pos, float ambientMode, float isDark) {
  float dA = length((uv - vec2(0.18, 0.16)) * vec2(1.15, 1.0));
  float dB = length((uv - vec2(0.84, 0.80)) * vec2(1.0, 1.2));
  vec3 micaTintA = mix(vec3(0.028, 0.034, 0.042), vec3(0.042, 0.052, 0.066), isDark);
  vec3 micaTintB = mix(vec3(-0.022, -0.018, -0.010), vec3(0.034, 0.026, 0.042), isDark);
  vec3 micaCol = baseCol + micaTintA * exp(-dA * dA * 2.6) + micaTintB * exp(-dB * dB * 2.8);

  float a1 = exp(-pow(length((uv - vec2(0.22, 0.24)) * vec2(1.1, 1.3)) * 1.45, 2.0));
  float a2 = exp(-pow(length((uv - vec2(0.76, 0.30)) * vec2(1.2, 1.1)) * 1.55, 2.0));
  float a3 = exp(-pow(length((uv - vec2(0.50, 0.85)) * vec2(0.9, 1.5)) * 1.45, 2.0));
  vec3 auroraShift = mix(
    vec3(-0.020, 0.008, 0.030) * a1 + vec3(0.026, -0.008, 0.028) * a2 + vec3(-0.014, 0.022, 0.016) * a3,
    vec3(-0.006, 0.032, 0.054) * a1 + vec3(0.040, 0.016, 0.058) * a2 + vec3(0.004, 0.038, 0.034) * a3,
    isDark
  );
  vec3 auroraCol = baseCol + auroraShift;

  float vigR = length((uv - vec2(0.5)) * vec2(1.22, 1.1));
  float vig = smoothstep(0.25, 0.98, vigR);
  vec3 vigCol = baseCol - vec3(mix(0.04, 0.068, isDark) * vig);

  float dither = (ign(pos) - 0.5) * 0.006;
  vec3 washed = baseCol;
  washed = mix(washed, micaCol + dither, step(0.5, ambientMode));
  washed = mix(washed, auroraCol + dither, step(1.5, ambientMode));
  washed = mix(washed, vigCol + dither, step(2.5, ambientMode));
  return clamp(washed, baseCol - vec3(0.075), baseCol + vec3(0.075));
}

void main() {
  vec2 pos = FlutterFragCoord().xy;
  vec2 safeSize = max(uSize, vec2(1.0));
  vec2 uv = pos / safeSize;
  float sc = clamp(uScale, 0.5, 2.0);
  float strength = clamp(uStrength, 0.0, 0.24);
  float luma = dot(uBaseColor, vec3(0.2126, 0.7152, 0.0722));
  float isDark = 1.0 - step(0.35, luma);

  vec3 canvasCol = applyAmbientWash(uBaseColor, uv, pos, uAmbientMode, isDark);
  vec2 ptrSafe = clamp(uPointer, vec2(-safeSize.x), safeSize * 2.0);
  float ptrProx = exp(-dot(pos - ptrSafe, pos - ptrSafe) / (250.0 * 250.0));

  // Pattern 0: Soft Felt / Matte Silicone Micro-Flocking
  float feltFine = (valueNoise(pos / (2.4 * sc)) - 0.5) * 0.42 + (ign(pos) - 0.5) * 0.24;
  float feltPile = (fbm(pos / (68.0 * sc)) - 0.5) * 0.62;
  float feltDome = ptrProx * 0.24;
  float p0 = feltFine + feltPile + feltDome;

  // Pattern 1: Gold-Fleck Xuan Paper (Mulberry Fibers + Sparse Voronoi Flecks)
  float xuanFibH = valueNoise(vec2(pos.x / (36.0 * sc), pos.y / (2.6 * sc)));
  float xuanFibD = valueNoise(vec2((pos.x * 0.75 + pos.y * 0.66) / (28.0 * sc), (pos.y * 0.75 - pos.x * 0.66) / (2.8 * sc)));
  float xuanTooth = (ign(pos) - 0.5) * 0.16 + ((xuanFibH + xuanFibD) * 0.5 - 0.5) * 0.52;
  float xfCellSize = 26.0 * sc;
  vec2 xfCell = floor(pos / xfCellSize);
  vec2 xfLoc = fract(pos / xfCellSize);
  float xfSeed = hash12(xfCell + vec2(7.1, 13.7));
  vec2 xfCenter = vec2(hash12(xfCell + vec2(3.7, 9.2)), hash12(xfCell + vec2(17.3, 4.1))) * 0.56 + 0.22;
  float xfShape = 1.0 - smoothstep(0.05, 0.13 + xfSeed * 0.05, length((xfLoc - xfCenter) * vec2(1.0, 1.35)));
  float xfMask = step(0.68, xfSeed) * xfShape;
  float xfGlint = xfMask * (0.45 + 0.55 * ptrProx);
  float p1 = xuanTooth + xfGlint * 0.95;

  // Pattern 2: Warm Walnut / Hinoki Wood Grain
  float woodWarp = fbm(vec2(pos.x / (180.0 * sc), pos.y / (42.0 * sc))) * 4.2;
  float ringPhase = pos.y / (13.0 * sc) + woodWarp + sin(pos.x / (140.0 * sc)) * 1.4;
  float woodRings = 0.5 + 0.5 * sin(ringPhase * 6.28318);
  float sharpGrain = pow(woodRings, 3.0);
  float woodPores = (valueNoise(vec2(pos.x / (22.0 * sc), pos.y / (1.8 * sc))) - 0.5) * 0.28;
  float satinSheen = (ptrProx - 0.2) * (0.28 + 0.35 * woodRings);
  float p2 = (woodRings - 0.5) * 0.56 - (sharpGrain - 0.31) * 0.38 + woodPores + satinSheen;

  // Pattern 3: Pencil Crosshatch Sketch Paper
  vec2 hA = mat2(0.7071, -0.7071, 0.7071, 0.7071) * pos;
  vec2 hB = mat2(0.8192, 0.5736, -0.5736, 0.8192) * pos;
  float hatchMaskA = smoothstep(0.46, 0.66, fbm(pos / (92.0 * sc)));
  float hatchMaskB = smoothstep(0.56, 0.76, fbm(pos / (110.0 * sc) + vec2(9.4, 4.2)));
  float lineA = 1.0 - smoothstep(0.18, 0.42, abs(fract(hA.y / (7.5 * sc)) - 0.5) * 2.0);
  float lineB = 1.0 - smoothstep(0.18, 0.42, abs(fract(hB.y / (8.5 * sc)) - 0.5) * 2.0);
  float hatch = (lineA * hatchMaskA * 0.48 + lineB * hatchMaskB * 0.36) * mix(-1.0, 0.85, isDark);
  float coldPress = (valueNoise(pos / (3.2 * sc)) - 0.5) * 0.20 + (ign(pos) - 0.5) * 0.14;
  float p3 = hatch + coldPress;

  float delta = p0;
  delta = mix(delta, p1, step(0.5, uPatternId));
  delta = mix(delta, p2, step(1.5, uPatternId));
  delta = mix(delta, p3, step(2.5, uPatternId));

  vec3 col = clamp(canvasCol + vec3(delta * strength), 0.0, 1.0);

  // Subtle warm gold-leaf luminance shift on Xuan flecks derived softly from base luminance.
  float isXuan = step(0.5, uPatternId) * (1.0 - step(1.5, uPatternId));
  vec3 fleckWarmth = vec3(0.08, 0.04, -0.05) * (0.4 + 0.6 * isDark);
  col = clamp(col + fleckWarmth * xfGlint * strength * 1.8 * isXuan, 0.0, 1.0);

  fragColor = vec4(col, 1.0);
}
