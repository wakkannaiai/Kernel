#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

// 0,1: uSize | 2: uExponent (e.g. 4.6) | 3: uDark | 4..6: uSurfaceRgb | 7..9: uAccent
uniform vec2 uSize;
uniform float uExponent;
uniform float uDark;
uniform vec3 uSurfaceRgb;
uniform vec3 uAccent;

out vec4 fragColor;

float sdSuperellipse(vec2 p, vec2 b, float n) {
  vec2 q = abs(p) / max(b, vec2(1.0));
  float e = max(n, 2.0);
  float k = pow(pow(q.x, e) + pow(q.y, e), 1.0 / e);
  return (k - 1.0) * min(b.x, b.y);
}

void main() {
  vec2 pos = FlutterFragCoord().xy;
  vec2 safeSize = max(uSize, vec2(1.0));
  vec2 uv = pos / safeSize;

  // Reserve clean inset margin for soft multi-scale optical shadow
  float insetX = 16.0;
  float insetTop = 10.0;
  float insetBottom = 22.0;
  vec2 shapeCenter = vec2(safeSize.x * 0.5, (insetTop + safeSize.y - insetBottom) * 0.5);
  vec2 halfBox = max(vec2(safeSize.x * 0.5 - insetX, (safeSize.y - insetTop - insetBottom) * 0.5), vec2(4.0));

  float n = clamp(uExponent, 2.2, 8.0);
  float d = sdSuperellipse(pos - shapeCenter, halfBox, n);
  float dShadow1 = sdSuperellipse(pos - shapeCenter - vec2(0.0, 5.0), halfBox, n);
  float dShadow2 = sdSuperellipse(pos - shapeCenter - vec2(0.0, 12.0), halfBox, n);

  float isDark = step(0.5, uDark);
  float s1 = exp(-max(dShadow1, 0.0) / 5.5) * mix(0.11, 0.42, isDark);
  float s2 = exp(-max(dShadow2, 0.0) / 14.0) * mix(0.12, 0.36, isDark);
  float ambientGlow = exp(-max(d, 0.0) / 16.0) * mix(0.05, 0.14, isDark);

  float bodyMask = 1.0 - smoothstep(-0.6, 0.7, d);
  float rim = (1.0 - smoothstep(0.0, 1.4, abs(d))) * bodyMask;
  float topBias = smoothstep(0.8, 0.0, uv.y);

  vec3 shadowCol = vec3(0.0);
  vec3 outerGlowCol = mix(uAccent, uSurfaceRgb * 0.5, 0.55);
  float outAlpha = clamp(s1 + s2 + ambientGlow, 0.0, 1.0);
  vec3 outRgb = mix(shadowCol, outerGlowCol, clamp(ambientGlow / max(outAlpha, 0.001), 0.0, 0.45));

  vec3 bodyCol = uSurfaceRgb;
  bodyCol += mix(vec3(1.0) * 0.35, uAccent * 0.05, isDark) * topBias * 0.12;
  vec3 rimNeutral = mix(uSurfaceRgb * 0.84, clamp(uSurfaceRgb + vec3(0.14), 0.0, 1.0), isDark);
  vec3 rimCol = mix(mix(rimNeutral, vec3(1.0), topBias * 0.65), mix(rimNeutral, uAccent, topBias * 0.32), isDark);
  bodyCol = mix(bodyCol, rimCol, rim * mix(0.7, 0.85, isDark));
  bodyCol = clamp(bodyCol, 0.0, 1.0);

  float finalAlpha = mix(outAlpha, 1.0, bodyMask);
  vec3 finalRgb = mix(outRgb * outAlpha, bodyCol, bodyMask);

  fragColor = vec4(clamp(finalRgb, 0.0, 1.0), clamp(finalAlpha, 0.0, 1.0));
}
