#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

// Uniform indices:
// 0,1: uSize (logical px)
// 2:   uTime (seconds)
// 3:   uDark (0.0 = light, 1.0 = dark)
// 4:   uGrain (default 0.028)
// 5:   uGlow (default 1.0)
// 6..8: uCanvasRgb | 9..11: uAccentRgb | 12..14: uAccent2Rgb
uniform vec2 uSize;
uniform float uTime;
uniform float uDark;
uniform float uGrain;
uniform float uGlow;
uniform vec3 uCanvasRgb;
uniform vec3 uAccentRgb;
uniform vec3 uAccent2Rgb;

out vec4 fragColor;

float interleavedGradientNoise(vec2 pixel) {
  return fract(52.9829189 * fract(dot(pixel, vec2(0.06711056, 0.00583715))));
}

void main() {
  vec2 pos = FlutterFragCoord().xy;
  vec2 safeSize = max(uSize, vec2(1.0));
  vec2 uv = pos / safeSize;
  float aspect = safeSize.x / safeSize.y;

  float t = uTime * 0.18;
  vec2 c1 = vec2(0.84 + sin(t * 0.9) * 0.06, 0.16 + cos(t * 0.7) * 0.05);
  vec2 c2 = vec2(0.16 + cos(t * 0.65) * 0.07, 0.86 + sin(t * 0.8) * 0.06);
  vec2 c3 = vec2(0.28 + sin(t * 0.45) * 0.05, 0.08 + cos(t * 0.5) * 0.04);

  vec2 d1 = (uv - c1) * vec2(aspect, 1.0);
  vec2 d2 = (uv - c2) * vec2(aspect, 1.0);
  vec2 d3 = (uv - c3) * vec2(aspect, 1.0);

  float w1 = exp(-dot(d1, d1) * 1.45);
  float w2 = exp(-dot(d2, d2) * 1.55);
  float w3 = exp(-dot(d3, d3) * 1.85);

  float isDark = step(0.5, uDark);
  float glow = clamp(uGlow, 0.0, 1.6);

  vec3 lightLobe1 = mix(uCanvasRgb, uAccentRgb, 0.14);
  vec3 lightLobe2 = mix(uCanvasRgb, uAccent2Rgb, 0.10);
  vec3 lightSheen = mix(uCanvasRgb, vec3(1.0), 0.14);

  vec3 lightCol = uCanvasRgb;
  lightCol = mix(lightCol, lightLobe1, clamp(w1 * 0.82 * glow, 0.0, 0.95));
  lightCol = mix(lightCol, lightLobe2, clamp(w2 * 0.75 * glow, 0.0, 0.90));
  lightCol = mix(lightCol, lightSheen, clamp(w3 * 0.50 * glow, 0.0, 0.65));

  vec3 darkLobe1 = mix(uCanvasRgb, uAccentRgb, 0.20);
  vec3 darkLobe2 = mix(uCanvasRgb, uAccent2Rgb, 0.15);
  vec3 darkSheen = clamp(uCanvasRgb + vec3(0.045), 0.0, 1.0);

  vec3 darkCol = uCanvasRgb;
  darkCol = mix(darkCol, darkLobe1, clamp(w1 * 0.92 * glow, 0.0, 0.95));
  darkCol = mix(darkCol, darkLobe2, clamp(w2 * 0.82 * glow, 0.0, 0.92));
  darkCol = mix(darkCol, darkSheen, clamp(w3 * 0.52 * glow, 0.0, 0.70));

  vec3 col = mix(lightCol, darkCol, isDark);

  // Interleaved Gradient Noise micro-grain to remove gradient banding
  float noise = interleavedGradientNoise(pos) - 0.5;
  col += noise * clamp(uGrain, 0.0, 0.12);

  fragColor = vec4(clamp(col, 0.0, 1.0), 1.0);
}
