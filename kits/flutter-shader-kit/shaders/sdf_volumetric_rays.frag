#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

// Atmospheric theme-tinted volumetric light shafts fanning cleanly behind child copy (zero demo pillars).
// 0,1: uSize | 2,3: uLightPos | 4: uTime | 5: uDark | 6: uCornerRadius | 7..9: uAccent
// 10..12: uBaseRgb | 13..15: uBorderRgb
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
    vec2 rel = pos - uLightPos;
    float lightDist = length(rel);
    float ang = atan(rel.y, rel.x);

    // Multi-harmonic soft god-ray shafts with slow breathing motion.
    float breath = 0.88 + 0.12 * sin(uTime * 0.8);
    float r1 = 0.5 + 0.5 * sin(ang * 5.0 + uTime * 0.22);
    float r2 = 0.5 + 0.5 * sin(ang * 9.0 - uTime * 0.15 + 1.4);
    float rays = pow(clamp(r1 * 0.62 + r2 * 0.38, 0.0, 1.0), 2.1);

    float span = max(max(sz.x, sz.y) * 0.82, 140.0);
    float radial = exp(-lightDist / span);
    float originFlare = exp(-lightDist / (span * 0.28));

    vec3 rayTint = mix(uAccent, mix(uAccent, vec3(1.0), 0.28), isDark);
    float shaftEnergy = (rays * radial * mix(0.11, 0.24, isDark) + originFlare * mix(0.06, 0.13, isDark)) * breath;
    vec3 col = uBaseRgb + rayTint * shaftEnergy;

    // Gentle edge vignette keeps focus centered and readable.
    float innerDist = max(-frameD, 0.0);
    float rim = 1.0 - smoothstep(0.0, 1.35, abs(frameD));
    float nearLip = 1.0 - smoothstep(0.0, 6.0, innerDist);
    col += rayTint * nearLip * originFlare * mix(0.08, 0.16, isDark);
    col = mix(col, mix(uBorderRgb, rayTint, originFlare * 0.35), rim * 0.72);
    col += (ign(pos) - 0.5) * 0.010;
    col = clamp(col, 0.0, 1.0);
    result = vec4(col * alpha, alpha);
  }

  fragColor = result;
}
