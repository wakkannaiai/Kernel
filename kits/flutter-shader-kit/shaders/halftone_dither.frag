#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

// 0,1: uSize | 2: uTime | 3: uMode (0=Bayer 4x4, 1=Halftone Dots) | 4: uDensity
// 5: uDark | 6: uCornerRadius | 7..9: uAccent | 10..12: uBaseRgb | 13..15: uBorderRgb
uniform vec2 uSize;
uniform float uTime;
uniform float uMode;
uniform float uDensity;
uniform float uDark;
uniform float uCornerRadius;
uniform vec3 uAccent;
uniform vec3 uBaseRgb;
uniform vec3 uBorderRgb;

out vec4 fragColor;

float sdRoundedBox(vec2 p, vec2 b, float r) {
  vec2 q = abs(p) - b + vec2(r);
  return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r;
}

// Pure-float 2x2 Bayer recursive threshold (zero bitwise integer ops)
float bayer2(vec2 a) {
  vec2 p = floor(mod(a, 2.0));
  return fract(p.x * 0.5 + p.y * p.y * 0.75);
}

float bayer4(vec2 pos) {
  vec2 p = floor(pos);
  return bayer2(p * 0.5) * 0.25 + bayer2(p);
}

void main() {
  vec2 pos = FlutterFragCoord().xy;
  vec2 safeSize = max(uSize, vec2(1.0));
  vec2 uv = pos / safeSize;

  float r = min(uCornerRadius, min(safeSize.x, safeSize.y) * 0.5 - 1.0);
  float d = sdRoundedBox(pos - safeSize * 0.5, safeSize * 0.5 - vec2(0.5), max(r, 0.0));
  float alpha = 1.0 - smoothstep(-0.5, 0.75, d);

  vec4 result = vec4(0.0);
  if (alpha > 0.001) {
    float wave = 0.5 + 0.5 * sin(uv.x * 4.2 + uTime * 0.85) * cos(uv.y * 3.1 - uTime * 0.45);
    float field = clamp(mix(1.0 - uv.x * 0.85 - uv.y * 0.35 + 0.22, wave, 0.48), 0.0, 1.0);
    float isDark = step(0.5, uDark);

    vec3 bg = uBaseRgb;
    vec3 ink = mix(uAccent, mix(vec3(0.12), vec3(0.96), isDark), 0.22);

    vec3 col;
    if (uMode < 0.5) {
      // Ordered Bayer 4x4 dithering
      float cell = max(uDensity, 2.0);
      float threshold = bayer4(pos / cell);
      float mask = step(threshold, field * 0.92);
      col = mix(bg, ink, mask * mix(0.75, 0.85, isDark));
    } else {
      // 30-degree rotated print halftone dots
      float c = 0.866025;
      float s = 0.5;
      mat2 rot = mat2(c, -s, s, c);
      float spacing = max(uDensity * 2.2, 6.0);
      vec2 cellUv = fract((rot * pos) / spacing) - 0.5;
      float dotRadius = 0.47 * sqrt(clamp(field, 0.0, 1.0));
      float dotMask = 1.0 - smoothstep(dotRadius - 0.06, dotRadius + 0.06, length(cellUv));
      col = mix(bg, ink, dotMask * mix(0.78, 0.88, isDark));
    }

    float rim = 1.0 - smoothstep(0.0, 1.3, abs(d));
    col = mix(col, uBorderRgb, rim * 0.55);
    col = clamp(col, 0.0, 1.0);
    result = vec4(col * alpha, alpha);
  }

  fragColor = result;
}
