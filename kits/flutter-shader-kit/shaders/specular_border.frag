#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

// Uniform indices:
// 0,1:  uSize (logical px)
// 2,3:  uPointer (local px; (-9999,-9999) when inactive)
// 4:    uRadius (spotlight radius px, default 230.0)
// 5:    uCornerRadius (default 8.0)
// 6:    uDark (0.0 = light, 1.0 = dark)
// 7:    uIntensity (default 1.0)
// 8..10: uAccent (RGB 0..1)
// 11:    uSurfaceStyle (0=clean, 1=paper/linen weave, 2=obsidian satin, 3=blueprint dot)
uniform vec2 uSize;
uniform vec2 uPointer;
uniform float uRadius;
uniform float uCornerRadius;
uniform float uDark;
uniform float uIntensity;
uniform vec3 uAccent;
uniform float uSurfaceStyle;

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

float interleavedGradientNoise(vec2 pixel) {
  return fract(52.9829189 * fract(dot(pixel, vec2(0.06711056, 0.00583715))));
}

void main() {
  vec2 pos = FlutterFragCoord().xy;
  vec2 safeSize = max(uSize, vec2(1.0));
  vec2 uv = pos / safeSize;

  float r = min(uCornerRadius, min(safeSize.x, safeSize.y) * 0.5 - 1.0);
  vec2 halfBox = safeSize * 0.5 - vec2(0.75);
  float d = sdRoundedBox(pos - safeSize * 0.5, halfBox, max(r, 0.0));

  float insideMask = 1.0 - smoothstep(-0.5, 0.75, d);
  if (insideMask <= 0.001) {
    fragColor = vec4(0.0);
    return;
  }

  float borderMask = (1.0 - smoothstep(0.0, 1.45, abs(d))) * insideMask;
  float distToPtr = length(pos - uPointer);
  float safeRad = max(uRadius, 1.0);
  float spot = exp(-distToPtr / safeRad);
  float innerWash = insideMask * exp(-distToPtr / (safeRad * 0.85));

  // Machined overhead studio rim + subtle vertical sheen (visible even without hover)
  float topRim = smoothstep(0.32, 0.0, uv.y) * borderMask;
  float topSheen = smoothstep(0.60, 0.0, uv.y) * insideMask;
  float bottomShade = smoothstep(0.55, 1.0, uv.y) * insideMask;

  float ign = interleavedGradientNoise(pos) - 0.5;
  float intensity = clamp(uIntensity, 0.0, 2.0);
  float isDark = step(0.5, uDark);

  // Preset-matched micro-surface finish separated into non-negative light/shade terms
  float texLight = 0.0;
  float texShade = 0.0;
  if (uSurfaceStyle > 0.5 && uSurfaceStyle < 1.5) {
    // Style 1: fine paper / linen weave + organic grain
    float weave = (sin(pos.x * 1.15) * 0.5 + sin(pos.y * 1.15) * 0.5) * 0.5;
    float fiber = weave + ign * 0.9;
    texLight = max(fiber, 0.0) * 0.032 * insideMask;
    texShade = max(-fiber, 0.0) * 0.032 * insideMask;
  } else if (uSurfaceStyle >= 1.5 && uSurfaceStyle < 2.5) {
    // Style 2: anodized obsidian satin directional micro-grain
    float rowNoise = hash12(vec2(floor(pos.y * 1.25), floor(pos.x * 0.018))) - 0.5;
    float satin = rowNoise * 0.72 + ign * 0.55;
    texLight = max(satin, 0.0) * 0.048 * insideMask;
    texShade = max(-satin, 0.0) * 0.036 * insideMask;
  } else if (uSurfaceStyle >= 2.5) {
    // Style 3: technical blueprint 14px micro-dot drafting pinpoints
    // Light mode uses subtle accent-tinted shaded dots; dark mode illuminates them gently with uAccent.
    vec2 cell = mod(pos, 14.0) - vec2(7.0);
    float dotMask = 1.0 - smoothstep(0.65, 1.35, length(cell));
    texShade = dotMask * 0.048 * (1.0 - isDark) * insideMask;
    texLight = (dotMask * 0.11 * isDark + max(ign, 0.0) * 0.018) * insideMask;
  }

  vec3 hiColor = mix(mix(uAccent, vec3(1.0), 0.56), mix(uAccent, vec3(1.0), 0.72), isDark);
  if (uSurfaceStyle >= 2.5 && isDark > 0.5) {
    hiColor = mix(uAccent, vec3(1.0), 0.28);
  }
  vec3 loColor = mix(vec3(0.32, 0.28, 0.24), vec3(0.0, 0.0, 0.0), isDark);
  if (uSurfaceStyle >= 2.5 && isDark < 0.5) {
    loColor = uAccent * 0.42;
  }

  vec3 rimColor = mix(uAccent, mix(uAccent, vec3(1.0), 0.55), isDark);
  float borderGlow = (1.0 - smoothstep(0.0, 5.5, abs(d))) * insideMask * spot * (1.0 - isDark) * 0.24;
  float cyberRimFloor = mix(0.08, 0.10, isDark) * borderMask * step(2.5, uSurfaceStyle);
  float rimAlpha = (borderMask * spot * mix(0.96, 0.98, isDark) + borderGlow + topRim * mix(0.42, 0.36, isDark) + cyberRimFloor) * intensity;
  float washAlpha = (innerWash * spot * mix(0.16, 0.15, isDark)) * intensity;
  float sheenAlpha = topSheen * mix(0.068, 0.055, isDark) * intensity;

  // Separate non-negative highlight vs shade contributions for safe premultiplied alpha
  vec3 hiRgb = rimColor * rimAlpha
      + uAccent * washAlpha
      + hiColor * (sheenAlpha + texLight);
  float hiAlpha = rimAlpha + washAlpha + sheenAlpha + texLight;

  float shadeAlpha = bottomShade * mix(0.044, 0.055, isDark) + texShade;
  vec3 loRgb = loColor * shadeAlpha;

  float finalAlpha = clamp(hiAlpha + shadeAlpha, 0.0, 1.0);
  vec3 finalRgb = finalAlpha > 0.001 ? clamp((hiRgb + loRgb) / finalAlpha, 0.0, 1.0) : vec3(0.0);

  fragColor = vec4(finalRgb * finalAlpha, finalAlpha);
}
