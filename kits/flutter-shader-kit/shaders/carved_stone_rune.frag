#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

// Dark Fantasy Carved Stone Rune Tablet Surface (Linear sRGB + Gooch chiselled bevels).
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

float fbm(vec2 p) {
  float v = 0.0;
  float amp = 0.5;
  for (int i = 0; i < 4; i++) {
    v += valueNoise(p) * amp;
    p = p * 2.1 + vec2(5.2, 13.7);
    amp *= 0.5;
  }
  return v;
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

  float chip = (fbm(pos / 14.0) - 0.5) * 2.8;
  float bevelCut = min(12.0, min(safeSize.x, safeSize.y) * 0.22);
  float d = sdChamferBox(pos - safeSize * 0.5, safeSize * 0.5 - vec2(2.4), bevelCut) + chip * 0.65;
  float mask = 1.0 - smoothstep(-0.5, 0.9, d);

  // Hammered slate stone micro-relief in Linear sRGB
  float stone = (fbm(pos / 24.0) - 0.5) * 0.045 + (hash12(floor(pos * 0.9)) - 0.5) * 0.015;
  vec3 fillLin = max(baseLin + vec3(stone), vec3(0.0));

  // Inner carved rune groove with soft accent glow halo driven by pointer
  float groove = 1.0 - smoothstep(0.0, 1.5, abs(d + 7.2));
  float grooveHalo = exp(-abs(d + 7.2) * 0.55) * 0.28;
  float grooveShade = 1.0 - smoothstep(0.0, 2.2, abs(d + 8.6));
  vec2 ptrUv = clamp(uPointer / safeSize, vec2(-0.5), vec2(1.5));
  float ptrGlow = exp(-dot(uv - ptrUv, uv - ptrUv) * 5.2);
  float runePulse = 0.26 + 0.66 * ptrGlow;

  fillLin = mix(fillLin, outlineLin, grooveShade * 0.42);
  fillLin = mix(fillLin, accentLin, (groove + grooveHalo * 0.65) * runePulse * 0.72);

  // Gooch warm-lit top-left / cool-shaded bottom-right chiselled edge rim
  float edgeRim = 1.0 - smoothstep(0.0, 2.4, abs(d + 1.2));
  float tlBias = clamp((1.0 - uv.x) * 0.5 + (1.0 - uv.y) * 0.5, 0.0, 1.0);
  vec3 warmRim = mix(baseLin, mix(accentLin, vec3(1.0), 0.35), 0.36);
  vec3 coolRim = outlineLin * vec3(0.90, 0.95, 1.0);
  vec3 rimShade = mix(coolRim, warmRim, tlBias);

  vec3 colLin = mix(fillLin, rimShade, edgeRim * 0.78);
  vec3 col = clamp(toSrgb(clamp(colLin, 0.0, 1.0)), 0.0, 1.0);
  fragColor = vec4(max(col, vec3(0.0)) * mask, mask);
}
