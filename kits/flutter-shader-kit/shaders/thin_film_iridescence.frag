#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

// 0,1: uSize | 2,3: uPointer | 4: uTime | 5: uDark | 6: uCornerRadius | 7: uFilmStrength
// 8..10: uBaseRgb | 11..13: uAccentRgb
uniform vec2 uSize;
uniform vec2 uPointer;
uniform float uTime;
uniform float uDark;
uniform float uCornerRadius;
uniform float uFilmStrength;
uniform vec3 uBaseRgb;
uniform vec3 uAccentRgb;

out vec4 fragColor;

float hash12(vec2 p) {
  vec3 p3 = fract(vec3(p.xyx) * 0.1031);
  p3 += dot(p3, p3.yzx + 33.33);
  return fract((p3.x + p3.y) * p3.z);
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
    vec2 ptrUv = uPointer / safeSize;
    vec2 viewShift = (uv - 0.5) - (ptrUv - 0.5) * 0.85;
    float dist = length(viewShift * vec2(safeSize.x / safeSize.y, 1.0));

    // Physical thin-film interference spectral phase
    float phase = dist * 1.45 + dot(uv, vec2(0.65, 0.42)) - dot(ptrUv, vec2(0.55, 0.3)) + sin(uTime * 0.32) * 0.12;
    vec3 spectrum = 0.5 + 0.5 * cos(6.28318 * (phase + vec3(0.0, 0.33, 0.67)));

    // Subtle horizontal metallic micro-brushing
    float brush = (hash12(vec2(floor(pos.y * 1.4), floor(pos.x * 0.02))) - 0.5) * 0.032;

    // Holographic specular sweep band
    float bandPos = ptrUv.x * 0.9 + ptrUv.y * 0.3 + sin(uTime * 0.4) * 0.15;
    float sheen = exp(-pow((uv.x * 0.85 + uv.y * 0.32 - bandPos) * 4.5, 2.0));

    float isDark = step(0.5, uDark);
    float strength = clamp(uFilmStrength, 0.0, 1.5);

    vec3 darkMetal = uBaseRgb + vec3(brush);
    vec3 darkCol = darkMetal + spectrum * (0.07 + 0.14 * sheen) * strength;
    darkCol += mix(uAccentRgb, spectrum, 0.5) * sheen * 0.10;

    vec3 lightMetal = uBaseRgb + vec3(brush);
    vec3 lightCol = mix(lightMetal, mix(lightMetal, spectrum, 0.52), (0.18 + 0.28 * sheen) * strength);
    lightCol += mix(uAccentRgb, vec3(1.0), 0.72) * sheen * 0.18;

    vec3 col = mix(lightCol, darkCol, isDark);

    // Iridescent machined border derived from accent + optical spectrum
    float rim = 1.0 - smoothstep(0.0, 1.65, abs(d));
    vec3 rimTint = mix(uAccentRgb, spectrum, 0.65);
    col = mix(col, rimTint, rim * mix(0.55, 0.72, isDark));
    col = clamp(col, 0.0, 1.0);
    result = vec4(col * alpha, alpha);
  }

  fragColor = result;
}
