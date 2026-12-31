#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

// Dynamic 9-slice anime border recoloring shader (GLSL 460).
// Adapts any dual-polarity 512x512 RGBA frame to the active OKLCH color mood
// by separating neutral structure from chromatic accents while preserving luminance.
// 0,1: uSize | 2: uSlicePx (source px in 512x512) | 3: uScale (logical scale factor)
// 4,5,6: uBorderRgb | 7,8,9: uAccentRgb | 10,11,12: uAccent2Rgb | 13,14,15: uInkRgb
// 16: uIsDark (0.0 light / 1.0 dark)
uniform vec2 uSize;
uniform float uSlicePx;
uniform float uScale;
uniform vec3 uBorderRgb;
uniform vec3 uAccentRgb;
uniform vec3 uAccent2Rgb;
uniform vec3 uInkRgb;
uniform float uIsDark;
uniform sampler2D uFrame;

out vec4 fragColor;

float nineSliceCoord(float p, float size, float slicePx, float scale) {
  float sNorm = clamp(slicePx / 512.0, 0.02, 0.45);
  float bEff = min(slicePx / max(scale, 0.5), size * 0.48);
  float innerSize = max(size - 2.0 * bEff, 0.001);
  float innerNorm = max(1.0 - 2.0 * sNorm, 0.001);

  float uLeft = (p / max(bEff, 0.001)) * sNorm;
  float uMid = sNorm + ((p - bEff) / innerSize) * innerNorm;
  float uRight = (1.0 - sNorm) + ((p - (size - bEff)) / max(bEff, 0.001)) * sNorm;

  float u = mix(uLeft, uMid, step(bEff, p));
  return mix(u, uRight, step(size - bEff, p));
}

void main() {
  vec2 pos = FlutterFragCoord().xy;
  vec2 safeSize = max(uSize, vec2(1.0));
  vec2 uv = vec2(
    nineSliceCoord(pos.x, safeSize.x, uSlicePx, uScale),
    nineSliceCoord(pos.y, safeSize.y, uSlicePx, uScale)
  );
  vec4 tex = texture(uFrame, clamp(uv, vec2(0.001), vec2(0.999)));
  if (tex.a < 0.004) {
    fragColor = vec4(0.0);
  } else {
    vec3 rgb = clamp(tex.rgb / max(tex.a, 0.004), 0.0, 1.0);
    float lum = dot(rgb, vec3(0.2126, 0.7152, 0.0722));
    float cMax = max(rgb.r, max(rgb.g, rgb.b));
    float cMin = min(rgb.r, min(rgb.g, rgb.b));
    float chroma = cMax - cMin;
    float warmness = clamp((rgb.r - rgb.b) * 0.9 + 0.5, 0.0, 1.0);

    // Structural neutral ramp preserving engraving depth across light & dark polarities.
    vec3 nDark = mix(uInkRgb * 0.88, uBorderRgb * 0.24, uIsDark);
    vec3 nMid = mix(uBorderRgb, mix(uBorderRgb, uAccentRgb, 0.25), 0.65);
    vec3 nHigh = mix(vec3(0.99), mix(uAccentRgb, vec3(1.0), 0.74), 0.45);
    vec3 neutralCol = mix(
      mix(nDark, nMid, clamp(lum * 2.0, 0.0, 1.0)),
      mix(nMid, nHigh, clamp((lum - 0.5) * 2.0, 0.0, 1.0)),
      step(0.5, lum)
    );

    // Ornamental chromatic ramp mapped smoothly between accent2 (cool) and accent (warm).
    vec3 targetAcc = mix(uAccent2Rgb, uAccentRgb, warmness);
    float aLum = clamp(dot(targetAcc, vec3(0.2126, 0.7152, 0.0722)), 0.14, 0.86);
    vec3 accDark = targetAcc * 0.26;
    vec3 accMid = targetAcc;
    vec3 accHigh = mix(targetAcc, vec3(1.0), 0.82);
    vec3 accentCol = mix(
      mix(accDark, accMid, clamp(lum / aLum, 0.0, 1.0)),
      mix(accMid, accHigh, clamp((lum - aLum) / max(1.0 - aLum, 0.01), 0.0, 1.0)),
      step(aLum, lum)
    );

    float accentWeight = smoothstep(0.05, 0.30, chroma);
    vec3 outRgb = mix(neutralCol, accentCol, accentWeight);
    fragColor = vec4(clamp(outRgb, 0.0, 1.0) * tex.a, tex.a);
  }
}
