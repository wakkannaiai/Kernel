#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

// Uniform indices:
// 0,1:   uSize (logical px)
// 2,3:   uPointer (local px; (-9999,-9999) when inactive)
// 4:     uDark (0.0 = light, 1.0 = dark)
// 5:     uCornerRadius
// 6..8:  uBaseRgb (theme recessed cavity color)
// 9..11: uAccentRgb (subtle pointer-proximity bevel glimmer)
// 12:    uDepth (default 1.0, clamped 0.0..1.5)
uniform vec2 uSize;
uniform vec2 uPointer;
uniform float uDark;
uniform float uCornerRadius;
uniform vec3 uBaseRgb;
uniform vec3 uAccentRgb;
uniform float uDepth;

out vec4 fragColor;

float sdRoundedBox(vec2 p, vec2 b, float r) {
  vec2 q = abs(p) - b + vec2(r);
  return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r;
}

float ign(vec2 pixel) {
  return fract(52.9829189 * fract(dot(pixel, vec2(0.06711056, 0.00583715))));
}

void main() {
  vec2 pos = FlutterFragCoord().xy;
  vec2 sz = max(uSize, vec2(1.0));
  vec2 uv = pos / sz;
  float r = max(min(uCornerRadius, min(sz.x, sz.y) * 0.5 - 1.0), 0.0);
  vec2 centered = pos - sz * 0.5;
  vec2 halfBox = sz * 0.5 - vec2(0.5);

  float d = sdRoundedBox(centered, halfBox, r);
  float alpha = 1.0 - smoothstep(-0.5, 0.75, d);
  if (alpha <= 0.001) {
    fragColor = vec4(0.0);
    return;
  }

  float isDark = step(0.5, uDark);
  float depth = clamp(uDepth, 0.0, 1.5);
  float toneScale = mix(0.42, 1.25, isDark);

  // Overhead recessed AO shadow along top & side walls + downward-shifted cavity lip
  float topWall = max(pos.y, 0.0);
  float sideWall = max(min(pos.x, sz.x - pos.x), 0.0);
  float dShifted = sdRoundedBox(centered - vec2(0.0, 2.5), halfBox, r);
  float cavityLip = smoothstep(-2.0, 3.0, dShifted) * (1.0 - smoothstep(0.0, 8.0, -d));

  float aoTop = exp(-topWall / 6.0) * 0.09;
  float aoSide = exp(-sideWall / 5.5) * 0.04;
  float ao = clamp((aoTop + aoSide + cavityLip * 0.05) * depth * toneScale, 0.0, 0.55);

  vec3 col = uBaseRgb * (1.0 - ao);

  // Ultra-fine tactile grain so recessed cavities feel milled rather than flat
  col += vec3((ign(pos) - 0.5) * 0.022);

  // Rim bevel: dark inner crease on top, crisp catch-light along bottom edge
  float rim = 1.0 - smoothstep(0.0, 1.4, abs(d));
  float topCrease = smoothstep(0.35, 0.0, uv.y) * rim;
  float bottomLip = smoothstep(0.55, 1.0, uv.y) * rim;

  col *= (1.0 - topCrease * mix(0.10, 0.24, isDark) * depth);
  col += mix(vec3(1.0) * 0.58, mix(vec3(1.0), uAccentRgb, 0.22) * 0.24, isDark) * bottomLip;

  // Subtle pointer-proximity accent glimmer along the carved rim
  float ptrGlow = exp(-length(pos - uPointer) / 180.0);
  col += uAccentRgb * ptrGlow * rim * 0.35;

  col = clamp(col, 0.0, 1.0);
  fragColor = vec4(col * alpha, alpha);
}
