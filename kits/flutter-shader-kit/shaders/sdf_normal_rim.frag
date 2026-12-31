#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

// 2.5D analytical perimeter bevel normal & Blinn-Phong rim lighting on the host frame itself.
// 0,1: uSize | 2,3: uLightPos | 4: uDark | 5: uCornerRadius | 6..8: uAccent
// 9..11: uBaseRgb | 12..14: uBorderRgb
uniform vec2 uSize;
uniform vec2 uLightPos;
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

float bevelHeight(vec2 p, vec2 sz, float r) {
  float d = sdRoundedBox(p - sz * 0.5, sz * 0.5 - vec2(0.5), r);
  float t = clamp(-d / 10.0, 0.0, 1.0);
  return sqrt(max(1.0 - (1.0 - t) * (1.0 - t), 0.0)) * 9.0;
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
    float bevelMask = 1.0 - smoothstep(0.0, 10.5, innerDist);

    // Analytical 2.5D normal from the card's own rounded bevel profile.
    float eps = 1.25;
    float hL = bevelHeight(pos - vec2(eps, 0.0), sz, r);
    float hR = bevelHeight(pos + vec2(eps, 0.0), sz, r);
    float hD = bevelHeight(pos - vec2(0.0, eps), sz, r);
    float hU = bevelHeight(pos + vec2(0.0, eps), sz, r);
    vec3 N = normalize(vec3(hL - hR, hD - hU, 2.0 * eps));

    vec3 L = normalize(vec3(uLightPos - pos, 96.0));
    vec3 H = normalize(L + vec3(0.0, 0.0, 1.0));
    float diff = max(dot(N, L), 0.0);
    float spec = pow(max(dot(N, H), 0.0), 34.0);
    float backSide = smoothstep(0.0, -0.75, dot(N.xy, L.xy));

    float lightDist = length(pos - uLightPos);
    float atten = exp(-lightDist / max(max(sz.x, sz.y) * 0.75, 180.0));
    vec3 lightCol = mix(mix(vec3(1.0), uAccent, 0.25), mix(uAccent, vec3(1.0), 0.35), isDark);

    // Calm interior fill with rich normal-lit bevel rim around the card perimeter.
    vec3 col = uBaseRgb + lightCol * atten * mix(0.02, 0.04, isDark);
    float rimShade = mix(0.10, 0.26, isDark) * backSide * bevelMask;
    col = mix(col, uBaseRgb * mix(0.82, 0.45, isDark), rimShade);
    float rimEdge = 1.0 - smoothstep(0.0, 2.6, innerDist);
    col += lightCol * bevelMask * (spec * mix(0.28, 0.42, isDark) + rimEdge * diff * mix(0.32, 0.48, isDark)) * (0.35 + 0.65 * atten);

    float frameRim = 1.0 - smoothstep(0.0, 1.25, abs(frameD));
    vec3 borderLit = mix(uBorderRgb, lightCol, clamp(diff * atten * 0.65, 0.0, 0.65));
    col = mix(col, borderLit, frameRim * 0.78);
    col = clamp(col, 0.0, 1.0);
    result = vec4(col * alpha, alpha);
  }

  fragColor = result;
}
