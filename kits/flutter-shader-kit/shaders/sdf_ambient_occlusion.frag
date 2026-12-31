#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

// Analytical inner-perimeter & corner crevice 2D SDF ambient occlusion (zero demo geometry).
// 0,1: uSize | 2,3: uPointer | 4: uAoEnabled (0 or 1) | 5: uDark | 6: uCornerRadius
// 7..9: uAccent | 10..12: uBaseRgb | 13..15: uBorderRgb
uniform vec2 uSize;
uniform vec2 uPointer;
uniform float uAoEnabled;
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

float ign(vec2 pixel) {
  return fract(52.9829189 * fract(dot(pixel, vec2(0.06711056, 0.00583715))));
}

void main() {
  vec2 pos = FlutterFragCoord().xy;
  vec2 sz = max(uSize, vec2(1.0));
  float r = max(min(uCornerRadius, min(sz.x, sz.y) * 0.5 - 1.0), 0.0);
  float frameD = sdRoundedBox(pos - sz * 0.5, sz * 0.5 - vec2(0.5), r);
  float alpha = 1.0 - smoothstep(-0.5, 0.75, frameD);

  vec4 result = vec4(0.0);
  if (alpha > 0.001) {
    float isDark = step(0.5, uDark);
    float innerDist = max(-frameD, 0.0);

    // Distance to nearest corner boosts crevice AO naturally in the 4 inner corners.
    vec2 fromCorner = min(pos, sz - pos);
    float cornerDist = length(fromCorner);
    float edgeAo = 1.0 - smoothstep(0.0, 14.0, innerDist);
    float cornerAo = 1.0 - smoothstep(0.0, 28.0, cornerDist);
    float occ = clamp(edgeAo * 0.62 + cornerAo * 0.45, 0.0, 1.0);
    float ao = mix(1.0, 1.0 - occ * mix(0.14, 0.34, isDark), step(0.5, uAoEnabled));

    vec3 shadowBase = mix(mix(uBaseRgb * 0.80, uBorderRgb, 0.35), uBaseRgb * 0.45, isDark);
    vec3 col = mix(shadowBase, uBaseRgb, ao);

    // Subtle pointer-responsive accent rim confined strictly near the outer lip.
    float ptrGlow = exp(-length(pos - uPointer) / 145.0);
    col += uAccent * ptrGlow * edgeAo * mix(0.05, 0.11, isDark);

    // Crisp subtle inner lip + micro anti-banding grain.
    float frameRim = 1.0 - smoothstep(0.0, 1.25, abs(frameD));
    col = mix(col, uBorderRgb, frameRim * mix(0.62, 0.55, isDark));
    col += (ign(pos) - 0.5) * 0.008;
    col = clamp(col, 0.0, 1.0);
    result = vec4(col * alpha, alpha);
  }

  fragColor = result;
}
