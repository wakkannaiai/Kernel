#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

// Steampunk / Artisan Patina Brass Double-Bevel Card Surface (Linear sRGB + Gooch bevels).
// 0,1: uSize | 2,3: uPointer | 4,5,6: uBaseRgb | 7,8,9: uAccentRgb | 10,11,12: uOutlineRgb
uniform vec2 uSize;
uniform vec2 uPointer;
uniform vec3 uBaseRgb;
uniform vec3 uAccentRgb;
uniform vec3 uOutlineRgb;

out vec4 fragColor;

vec3 toLinear(vec3 c) {
  return pow(max(c, vec3(0.0001)), vec3(2.2));
}

vec3 toSrgb(vec3 c) {
  return pow(max(c, vec3(0.0001)), vec3(1.0 / 2.2));
}

float hash12(vec2 p) {
  vec3 p3 = fract(vec3(p.xyx) * 0.1031);
  p3 += dot(p3, p3.yzx + 33.33);
  return fract((p3.x + p3.y) * p3.z);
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

float sdChamferBox(vec2 p, vec2 b, float c) {
  vec2 d = abs(p) - b;
  float box = max(d.x, d.y);
  float oct = (abs(p.x) + abs(p.y) - (b.x + b.y - c)) * 0.70710678;
  return max(box, oct);
}

void main() {
  vec2 pos = FlutterFragCoord().xy;
  vec2 safeSize = max(uSize, vec2(1.0));
  vec2 uv = pos / safeSize;

  vec3 baseLin = toLinear(uBaseRgb);
  vec3 accentLin = toLinear(uAccentRgb);
  vec3 outlineLin = toLinear(uOutlineRgb);

  float chamfer = min(14.0, min(safeSize.x, safeSize.y) * 0.22);
  float d = sdChamferBox(pos - safeSize * 0.5, safeSize * 0.5 - vec2(1.2), chamfer);
  float mask = 1.0 - smoothstep(-0.4, 0.8, d);

  // Horizontal brushed satin micro-streaks
  float brush = (valueNoise(vec2(pos.x * 0.035, pos.y * 0.9)) - 0.5) * 0.028;
  vec3 fillLin = max(baseLin + vec3(brush), vec3(0.0));

  // Aged patina mottling concentrated subtly along outer bevel margin
  float edgeBand = 1.0 - smoothstep(0.0, 16.0, -d);
  float patina = smoothstep(0.45, 0.82, valueNoise(pos / 22.0)) * edgeBand;
  fillLin = mix(fillLin, mix(outlineLin, accentLin, 0.42), patina * 0.24);

  // Pointer-driven anisotropic brass gleam + Gooch warm/cool bevel shading
  vec2 ptrUv = clamp(uPointer / safeSize, vec2(-0.5), vec2(1.5));
  float specSweep = exp(-pow(((uv.x - ptrUv.x) * 0.85 + (uv.y - ptrUv.y) * 0.55) * 2.6, 2.0));
  float tlBias = clamp((1.0 - uv.x) * 0.5 + (1.0 - uv.y) * 0.5, 0.0, 1.0);

  float outerBevel = 1.0 - smoothstep(0.0, 2.2, abs(d + 1.0));
  float innerBevel = 1.0 - smoothstep(0.0, 1.3, abs(d + 5.8));
  vec3 warmBrass = mix(accentLin, vec3(1.0, 0.98, 0.95), 0.20 + 0.36 * specSweep);
  vec3 coolBrass = mix(outlineLin, accentLin, 0.28) * vec3(0.92, 0.96, 1.0);
  vec3 brassEdge = mix(coolBrass, warmBrass, tlBias * 0.72 + specSweep * 0.28);

  vec3 colLin = mix(fillLin, brassEdge, innerBevel * 0.65);
  colLin = mix(colLin, mix(outlineLin, brassEdge, 0.58 + 0.32 * specSweep), outerBevel * 0.92);
  vec3 col = clamp(toSrgb(clamp(colLin, 0.0, 1.0)), 0.0, 1.0);

  fragColor = vec4(max(col, vec3(0.0)) * mask, mask);
}
