#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

// Clean print-grade SDF soft-shadowed surface derived strictly from the host frame bounds.
// 0,1: uSize | 2,3: uLightPos | 4: uLightRadius | 5: uDark | 6: uCornerRadius
// 7..9: uAccent | 10..12: uBaseRgb | 13..15: uBorderRgb
uniform vec2 uSize;
uniform vec2 uLightPos;
uniform float uLightRadius;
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
    vec2 lightDir = normalize(uLightPos - center + vec2(0.0001));
    vec2 localDir = normalize(pos - center + vec2(0.0001));
    float lightFacing = dot(localDir, lightDir);

    // Subtle overhead editorial wash kept <= 0.035 shift so reading text stays razor legible.
    float rad = max(uLightRadius, 120.0);
    float lightDist = length(pos - uLightPos);
    float softWash = exp(-(lightDist * lightDist) / (rad * rad * 3.8));
    vec3 col = uBaseRgb + (mix(vec3(1.0), uAccent, 0.14) - uBaseRgb) * softWash * mix(0.030, 0.042, isDark);

    // Delicate contact depth strictly tucked along the edge opposite uLightPos.
    float edgeBand = 1.0 - smoothstep(0.0, 12.0, innerDist);
    float shadeSide = smoothstep(-0.15, 0.85, -lightFacing);
    vec3 shadeColor = mix(mix(uBaseRgb * 0.84, uBorderRgb, 0.35), uBaseRgb * 0.55, isDark);
    col = mix(col, shadeColor, edgeBand * shadeSide * mix(0.28, 0.34, isDark));

    // Fine gallery rim catchlight along the light-facing lip.
    float lipBand = 1.0 - smoothstep(0.0, 2.2, innerDist);
    float catchSide = smoothstep(-0.1, 0.9, lightFacing);
    vec3 catchColor = mix(vec3(1.0), mix(uAccent, vec3(1.0), 0.55), isDark);
    col = mix(col, catchColor, lipBand * catchSide * mix(0.22, 0.10, isDark));

    // Anti-banding micro grain.
    col += (ign(pos) - 0.5) * 0.008;

    float frameRim = 1.0 - smoothstep(0.0, 1.25, abs(frameD));
    col = mix(col, uBorderRgb, frameRim * mix(0.68, 0.55, isDark));
    col = clamp(col, 0.0, 1.0);
    result = vec4(col * alpha, alpha);
  }

  fragColor = result;
}
