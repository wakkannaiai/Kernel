#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

// 0,1: uSize | 2: uTime | 3,4: uPointer | 5: uMode (0=Dots, 1=Blueprint, 2=Contours)
// 6: uDark | 7: uCornerRadius | 8..10: uAccent | 11..13: uBaseRgb | 14..16: uBorderRgb
uniform vec2 uSize;
uniform float uTime;
uniform vec2 uPointer;
uniform float uMode;
uniform float uDark;
uniform float uCornerRadius;
uniform vec3 uAccent;
uniform vec3 uBaseRgb;
uniform vec3 uBorderRgb;

out vec4 fragColor;

float hash21(vec2 p) {
  p = fract(p * vec2(127.1, 311.7));
  p += dot(p, p + 34.12);
  return fract(p.x * p.y);
}

float vnoise(vec2 p) {
  vec2 i = floor(p);
  vec2 f = fract(p);
  vec2 u = f * f * (3.0 - 2.0 * f);
  return mix(
    mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
    mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x),
    u.y
  );
}

float fbm2(vec2 p) {
  return 0.6 * vnoise(p) + 0.4 * vnoise(mat2(1.6, 1.2, -1.2, 1.6) * p + vec2(3.1, 7.2));
}

float sdRoundedBox(vec2 p, vec2 b, float r) {
  vec2 q = abs(p) - b + vec2(r);
  return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r;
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
    float isDark = step(0.5, uDark);
    float ptrSpot = exp(-length(pos - uPointer) / 170.0);
    vec3 bg = uBaseRgb;
    vec3 baseLine = uBorderRgb;
    vec3 litLine = mix(uAccent, vec3(1.0), isDark * 0.35);

    float pattern = 0.0;
    if (uMode < 0.5) {
      // Crisp engineering dot matrix
      vec2 g = fract(pos / 18.0) - 0.5;
      float dist = length(g * 18.0);
      pattern = (1.0 - smoothstep(1.05, 1.9, dist)) * (0.65 + 0.55 * ptrSpot);
    } else if (uMode < 1.5) {
      // Major + minor blueprint grid
      vec2 minor = abs(fract(pos / 16.0 - 0.5) - 0.5) * 16.0;
      vec2 major = abs(fract(pos / 64.0 - 0.5) - 0.5) * 64.0;
      float minorLine = 1.0 - smoothstep(0.45, 1.15, min(minor.x, minor.y));
      float majorLine = 1.0 - smoothstep(0.55, 1.35, min(major.x, major.y));
      pattern = clamp(minorLine * 0.42 + majorLine * 0.85, 0.0, 1.0);
      bg = mix(uBaseRgb, uAccent, 0.06);
    } else {
      // Smooth topographic contour isolines
      float aspect = safeSize.x / safeSize.y;
      vec2 np = vec2(uv.x * aspect, uv.y) * 2.6 + vec2(uTime * 0.08, -uTime * 0.06);
      float h = fbm2(np);
      float contour = abs(fract(h * 7.5) - 0.5);
      float majorContour = abs(fract(h * 1.5) - 0.5);
      float line = 1.0 - smoothstep(0.04, 0.12, contour);
      float heavy = 1.0 - smoothstep(0.015, 0.045, majorContour);
      pattern = clamp(line * 0.55 + heavy * 0.9, 0.0, 1.0);
    }

    vec3 lineColor = mix(baseLine, litLine, clamp(ptrSpot * 1.1, 0.0, 1.0));
    vec3 col = mix(bg, lineColor, clamp(pattern * (0.68 + 0.35 * ptrSpot), 0.0, 1.0));
    col += litLine * ptrSpot * 0.06;

    float rim = 1.0 - smoothstep(0.0, 1.4, abs(d));
    col = mix(col, lineColor, rim * (0.32 + 0.48 * ptrSpot));
    col = clamp(col, 0.0, 1.0);
    result = vec4(col * alpha, alpha);
  }

  fragColor = result;
}
