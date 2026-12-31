#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

// Tactile Clay / Soft Silicone Emboss Card Surface (Linear sRGB + Gooch warm/cool + SSS rim).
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

float sdSquircle(vec2 p, vec2 b, float r) {
  vec2 q = abs(p) - b + vec2(r);
  vec2 m = max(q, 0.0);
  float dist = pow(pow(m.x, 2.4) + pow(m.y, 2.4), 1.0 / 2.4);
  return min(max(q.x, q.y), 0.0) + dist - r;
}

void main() {
  vec2 pos = FlutterFragCoord().xy;
  vec2 safeSize = max(uSize, vec2(1.0));
  vec2 uv = pos / safeSize;

  vec3 baseLin = toLinear(uBaseRgb);
  vec3 accentLin = toLinear(uAccentRgb);
  vec3 outlineLin = toLinear(uOutlineRgb);

  float r = min(20.0, min(safeSize.x, safeSize.y) * 0.28);
  vec2 centered = pos - safeSize * 0.5;
  float d = sdSquircle(centered, safeSize * 0.5 - vec2(1.5), r);
  float mask = 1.0 - smoothstep(-0.5, 0.9, d);

  // Pillow dome height falloff from edge inward
  float edgeIn = clamp(-d / max(r * 1.15, 1.0), 0.0, 1.0);
  float pillow = sqrt(max(edgeIn * (2.0 - edgeIn), 0.0));

  // Gooch warm key-light highlight (top-left) & cool recessed shadow (bottom-right) in linear light
  float diag = clamp((1.0 - uv.x) * 0.52 + (1.0 - uv.y) * 0.48, 0.0, 1.0);
  vec3 warmKey = mix(baseLin, accentLin, 0.10) + vec3(0.11, 0.105, 0.092);
  vec3 coolRecess = mix(baseLin, outlineLin, 0.18) * vec3(0.95, 0.97, 1.0);
  vec3 fillLin = mix(coolRecess, warmKey, smoothstep(0.18, 0.88, diag) * pillow + 0.28 * diag);

  // Subtle SSS terminator glow hugging the curvature transition band
  float terminator = exp(-pow((edgeIn - 0.32) * 5.2, 2.0)) * (0.45 + 0.55 * (1.0 - diag));
  fillLin = mix(fillLin, mix(baseLin, accentLin, 0.48), terminator * 0.16);

  // Matte micro-silicone tooth
  float grain = (hash12(floor(pos * 0.9)) - 0.5) * 0.018;
  fillLin += vec3(grain);

  // Soft inflatable top-left specular rim + pointer dome reflection
  float topRim = (1.0 - smoothstep(0.0, 4.5, abs(d + 3.2))) * smoothstep(0.25, 0.9, diag);
  fillLin = mix(fillLin, mix(baseLin, vec3(1.0), 0.62), topRim * 0.42);

  vec2 ptrUv = clamp(uPointer / safeSize, vec2(-0.4), vec2(1.4));
  float domeSheen = exp(-dot(uv - ptrUv, uv - ptrUv) * 5.2) * 0.08 * pillow;
  fillLin = mix(fillLin, vec3(1.0), domeSheen);

  float outline = 1.0 - smoothstep(0.0, 1.4, abs(d + 0.6));
  vec3 colLin = mix(fillLin, mix(baseLin, outlineLin, 0.42), outline * 0.52);
  vec3 col = clamp(toSrgb(clamp(colLin, 0.0, 1.0)), 0.0, 1.0);

  fragColor = vec4(max(col, vec3(0.0)) * mask, mask);
}
