#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

// 0,1: uSize | 2,3: uPointer | 4: uBrushAngle | 5: uDark | 6: uCornerRadius
// 7..9: uBaseRgb | 10..12: uAccentRgb | 13..15: uOutlineRgb
uniform vec2 uSize;
uniform vec2 uPointer;
uniform float uBrushAngle;
uniform float uDark;
uniform float uCornerRadius;
uniform vec3 uBaseRgb;
uniform vec3 uAccentRgb;
uniform vec3 uOutlineRgb;

out vec4 fragColor;

vec3 toLinear(vec3 c) {
  return pow(max(c, vec3(0.0001)), vec3(2.2));
}

vec3 toSrgb(vec3 c) {
  return pow(max(c, vec3(0.0001)), vec3(1.0 / 2.2));
}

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
    float ca = cos(uBrushAngle);
    float sa = sin(uBrushAngle);
    mat2 rot = mat2(ca, -sa, sa, ca);
    vec2 pCentered = pos - safeSize * 0.5;
    vec2 br = rot * pCentered;

    // Fine directional brushed metal micro-grooves
    float rowNoise1 = hash12(vec2(floor(br.y * 1.15), floor(br.x * 0.015)));
    float rowNoise2 = hash12(vec2(floor(br.y * 2.1), 17.3));
    float groove = (rowNoise1 * 0.65 + rowNoise2 * 0.35 - 0.5);

    // Anisotropic elliptical specular band rotating toward cursor
    vec2 ptrOffset = (uPointer - safeSize * 0.5) / safeSize;
    float sweepCenter = dot(rot * (uv - 0.5), vec2(1.0, 0.35));
    float ptrShift = clamp(ptrOffset.x * 0.9 + ptrOffset.y * 0.4, -0.55, 0.55);

    float anisoBroad = exp(-pow((sweepCenter - ptrShift) * 2.6, 2.0));
    float anisoSharp = exp(-pow((sweepCenter - ptrShift * 1.12) * 8.5, 2.0));
    float anisoCross = exp(-pow((uv.y - 0.5 - ptrOffset.y * 0.5) * 1.4, 2.0));

    float radialSpin = atan(pCentered.y, pCentered.x);
    float ptrAngle = atan(uPointer.y - safeSize.y * 0.5, uPointer.x - safeSize.x * 0.5);
    float lobe = pow(abs(cos(radialSpin - ptrAngle)), 6.0) * 0.28;

    float isDark = step(0.5, uDark);
    vec3 baseLin = toLinear(uBaseRgb);
    vec3 accentLin = toLinear(uAccentRgb);
    vec3 outlineLin = toLinear(uOutlineRgb);

    // Dark satin: strictly bounded additive sheen keeping max sRGB channel <= ~0.36
    vec3 darkSpecTint = mix(baseLin + vec3(0.05), accentLin, 0.30);
    float darkSheen = clamp(anisoBroad * 0.055 + anisoSharp * 0.065 + lobe * anisoCross * 0.045, 0.0, 0.14);
    vec3 darkLin = max(baseLin + vec3(groove * 0.014), vec3(0.0));
    darkLin = darkLin + darkSpecTint * (darkSheen * 1.45) + vec3(darkSheen * 0.16);
    darkLin = min(darkLin, baseLin + vec3(0.075));

    // Light brushed metal: shadowed satin valleys + accent-tinted sweep ribbon so sheen reads cleanly on bright cards
    vec3 lightValley = max(baseLin * 0.90, vec3(0.0));
    vec3 lightHi = mix(baseLin, vec3(1.0), 0.38) + accentLin * 0.08;
    vec3 lightAccentStreak = mix(baseLin, mix(accentLin, vec3(0.18, 0.22, 0.30), 0.28), 0.20);
    float lightSheen = clamp(anisoBroad * 0.28 + anisoSharp * 0.34 + lobe * 0.24, 0.0, 0.56);
    vec3 lightLin = max(mix(lightValley, baseLin, clamp(anisoBroad * 0.85 + 0.22, 0.0, 1.0)) + vec3(groove * 0.030), vec3(0.0));
    lightLin = mix(lightLin, lightAccentStreak, clamp(anisoSharp * 0.45 + lobe * 0.32, 0.0, 0.52));
    lightLin = mix(lightLin, lightHi, lightSheen * 0.55);

    vec3 colLin = mix(lightLin, darkLin, isDark);

    // Machined 1px metallic bezel edge derived strictly from outline + accent
    float rim = 1.0 - smoothstep(0.0, 1.5, abs(d));
    float topEdge = smoothstep(0.55, 0.0, uv.y) * rim;
    float ptrDistRim = length(pos - uPointer);
    float rimSpot = exp(-ptrDistRim / max(min(safeSize.x, safeSize.y) * 0.9, 140.0)) * rim * (1.0 - isDark);
    vec3 topRimLin = mix(outlineLin, mix(accentLin, vec3(1.0), 0.35), 0.55);
    colLin = mix(colLin, outlineLin, rim * 0.55 * (1.0 - topEdge));
    colLin = mix(colLin, topRimLin, clamp(topEdge * mix(0.65, 0.72, isDark) + rimSpot * 0.55, 0.0, 0.92));

    vec3 col = clamp(toSrgb(clamp(colLin, 0.0, 1.0)), 0.0, 1.0);
    result = vec4(col * alpha, alpha);
  }

  fragColor = result;
}
