#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

// East Asian Sumi-e Ink Bleed & Xuan Paper Card Surface (Linear sRGB + five-tone ink wash).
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
    p = p * 2.05 + vec2(7.3, 15.1);
    amp *= 0.5;
  }
  return v;
}

float sdRoundedBox(vec2 p, vec2 b, float r) {
  vec2 q = abs(p) - b + vec2(r);
  return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r;
}

void main() {
  vec2 pos = FlutterFragCoord().xy;
  vec2 safeSize = max(uSize, vec2(1.0));
  vec2 uv = pos / safeSize;

  vec3 baseLin = toLinear(uBaseRgb);
  vec3 accentLin = toLinear(uAccentRgb);
  vec3 outlineLin = toLinear(uOutlineRgb);

  float bleedNoise = (fbm(pos / 18.0) - 0.5) * 4.2;
  float r = min(8.0, min(safeSize.x, safeSize.y) * 0.18);
  float dBase = sdRoundedBox(pos - safeSize * 0.5, safeSize * 0.5 - vec2(4.0), r);
  float dBleed = dBase + bleedNoise;
  float mask = 1.0 - smoothstep(-1.2, 1.6, dBleed);

  // Subtle Xuan paper fibers leaving central reading area clean (liubai)
  float fiberH = (valueNoise(vec2(pos.x * 0.05, pos.y * 0.65)) - 0.5) * 0.020;
  float tooth = (hash12(floor(pos * 0.85)) - 0.5) * 0.015;
  vec3 fillLin = max(baseLin + vec3(fiberH + tooth), vec3(0.0));

  // Five-tone ink wash gradation (clear -> light -> heavy -> dense -> charred) in Linear sRGB
  float cornerProx = exp(-dot(uv - vec2(0.06, 0.08), uv - vec2(0.06, 0.08)) * 6.5)
                   + exp(-dot(uv - vec2(0.94, 0.92), uv - vec2(0.94, 0.92)) * 7.5);
  float washField = clamp(cornerProx * fbm(pos / 28.0) * 0.28, 0.0, 0.22);
  float toneStep = mix(washField, floor(washField * 5.0 + 0.5) / 5.0, 0.35);
  fillLin = mix(fillLin, outlineLin, toneStep * 0.48);

  // Feibai dry-brush gaps along charred ink border
  float brushGap = smoothstep(0.28, 0.52, fbm(pos / 11.0 + vec2(3.1, 8.7)));
  float stroke = (1.0 - smoothstep(0.0, 2.2, abs(dBase + 1.2 + bleedNoise * 0.45))) * (0.45 + 0.55 * brushGap);
  float halo = exp(-max(abs(dBase + 2.0), 0.0) * 0.42) * 0.14 * brushGap;

  // Faint vermilion/accent inner seal hairline driven by uAccentRgb
  float innerSeal = (1.0 - smoothstep(0.0, 0.9, abs(dBase + 6.5))) * 0.30;
  vec2 ptrUv = clamp(uPointer / safeSize, vec2(-0.5), vec2(1.5));
  float sheen = exp(-dot(uv - ptrUv, uv - ptrUv) * 6.0) * 0.032;

  vec3 colLin = mix(fillLin, accentLin, innerSeal);
  colLin = mix(colLin, outlineLin, halo + stroke * 0.72);
  colLin += vec3(sheen);
  vec3 col = clamp(toSrgb(clamp(colLin, 0.0, 1.0)), 0.0, 1.0);

  fragColor = vec4(max(col, vec3(0.0)) * mask, mask);
}
