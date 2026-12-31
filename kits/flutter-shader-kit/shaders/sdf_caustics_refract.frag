#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

// Optical perimeter Fresnel refraction & chromatic caustic shimmer along host frame edges (zero demo sphere).
// 0,1: uSize | 2,3: uLightPos | 4: uTime | 5: uDark | 6: uCornerRadius
// 7..9: uAccent | 10..12: uBaseRgb | 13..15: uBorderRgb
uniform vec2 uSize;
uniform vec2 uLightPos;
uniform float uTime;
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
    vec2 center = sz * 0.5;
    vec2 dirFromLight = normalize(center - uLightPos + vec2(0.0001));
    vec2 relNorm = normalize(pos - center + vec2(0.0001));
    float exitFacing = smoothstep(-0.15, 0.9, dot(relNorm, dirFromLight));
    float entryFacing = smoothstep(-0.15, 0.9, dot(relNorm, -dirFromLight));

    // Chromatic Fresnel edge ribbons strictly confined to the perimeter band so interior copy stays clean.
    float band = 1.0 - smoothstep(0.0, 22.0, innerDist);
    float wavePhase = (pos.x * 0.032 + pos.y * 0.026) + uTime * 1.1;
    float cR = 0.5 + 0.5 * sin(wavePhase - 0.55);
    float cG = 0.5 + 0.5 * sin(wavePhase);
    float cB = 0.5 + 0.5 * sin(wavePhase + 0.55);
    vec3 dispersed = mix(vec3(cR, cG, cB), uAccent, 0.58);

    float ribbon = exp(-pow((innerDist - 4.5) / 5.5, 2.0));
    float innerGlow = band * exitFacing * (0.45 + 0.55 * cG);

    vec3 col = uBaseRgb;
    col += dispersed * (ribbon * exitFacing * mix(0.14, 0.28, isDark) + innerGlow * mix(0.06, 0.14, isDark));
    col += mix(vec3(1.0), uAccent, 0.35) * (1.0 - smoothstep(0.0, 3.0, innerDist)) * entryFacing * mix(0.24, 0.34, isDark);

    float frameRim = 1.0 - smoothstep(0.0, 1.3, abs(frameD));
    vec3 rimCol = mix(uBorderRgb, mix(uAccent, vec3(1.0), 0.35), (entryFacing + exitFacing) * 0.32);
    col = mix(col, rimCol, frameRim * 0.78);
    col += (ign(pos) - 0.5) * 0.008;
    col = clamp(col, 0.0, 1.0);
    result = vec4(col * alpha, alpha);
  }

  fragColor = result;
}
