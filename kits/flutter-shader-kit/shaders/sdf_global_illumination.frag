#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

// Smooth dual-accent 2D indirect radiance bounce behind real UI copy (zero fake walls or color blobs).
// 0,1: uSize | 2,3: uPointer | 4: uTime | 5: uDark | 6: uCornerRadius
// 7..9: uAccent | 10..12: uAccent2 | 13..15: uBaseRgb | 16..18: uBorderRgb
uniform vec2 uSize;
uniform vec2 uPointer;
uniform float uTime;
uniform float uDark;
uniform float uCornerRadius;
uniform vec3 uAccent;
uniform vec3 uAccent2;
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
  vec2 uv = pos / sz;
  float r = max(min(uCornerRadius, min(sz.x, sz.y) * 0.5 - 1.0), 0.0);
  float frameD = sdRoundedBox(pos - sz * 0.5, sz * 0.5 - vec2(0.5), r);
  float alpha = 1.0 - smoothstep(-0.5, 0.75, frameD);

  vec4 result = vec4(0.0);
  if (alpha > 0.001) {
    float isDark = step(0.5, uDark);
    float innerDist = max(-frameD, 0.0);
    float drift = 0.06 * sin(uTime * 0.45);

    // Indirect bounce anchored near opposite perimeter corners, leaving center calm for text.
    vec2 bounceA = vec2(0.06 + drift, 0.14);
    vec2 bounceB = vec2(0.94 - drift, 0.86);
    float dA = length(uv - bounceA);
    float dB = length(uv - bounceB);
    float dPtr = length(pos - uPointer) / max(max(sz.x, sz.y) * 0.65, 120.0);

    float gA = exp(-dA * dA * 2.8);
    float gB = exp(-dB * dB * 2.8);
    float gPtr = exp(-dPtr * dPtr * 2.4);

    vec3 bounce = uAccent * gA + uAccent2 * gB + mix(uAccent, uAccent2, 0.5) * gPtr * 0.65;
    vec3 col = uBaseRgb + bounce * mix(0.075, 0.18, isDark);

    // Rim catches stronger indirect bounce along the frame lip.
    float rimGlow = 1.0 - smoothstep(0.0, 2.5, innerDist);
    float frameRim = 1.0 - smoothstep(0.0, 1.3, abs(frameD));
    vec3 rimTint = mix(uBorderRgb, clamp(uBorderRgb + bounce * 0.55, 0.0, 1.0), 0.72);
    col += bounce * rimGlow * mix(0.06, 0.16, isDark);
    col = mix(col, rimTint, frameRim * 0.78);
    col += (ign(pos) - 0.5) * 0.010;
    col = clamp(col, 0.0, 1.0);
    result = vec4(col * alpha, alpha);
  }

  fragColor = result;
}
