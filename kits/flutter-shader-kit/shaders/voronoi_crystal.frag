#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

// 0,1: uSize | 2: uTime | 3,4: uPointer | 5: uScale | 6: uDark | 7: uCornerRadius
// 8..10: uBaseRgb | 11..13: uAccentRgb
uniform vec2 uSize;
uniform float uTime;
uniform vec2 uPointer;
uniform float uScale;
uniform float uDark;
uniform float uCornerRadius;
uniform vec3 uBaseRgb;
uniform vec3 uAccentRgb;

out vec4 fragColor;

vec2 hash22(vec2 p) {
  p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
  return fract(sin(p) * 43758.5453);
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
    float aspect = safeSize.x / safeSize.y;
    float scale = max(uScale, 1.5);
    vec2 p = vec2(uv.x * aspect, uv.y) * scale;
    vec2 n = floor(p);
    vec2 f = fract(p);

    float f1 = 8.0;
    float f2 = 8.0;
    vec2 bestId = vec2(0.0);
    float t = uTime * 0.45;

    for (int j = -1; j <= 1; j++) {
      for (int i = -1; i <= 1; i++) {
        vec2 g = vec2(float(i), float(j));
        vec2 o = hash22(n + g);
        o = 0.5 + 0.42 * sin(t + 6.28318 * o);
        vec2 diff = g + o - f;
        float dist = length(diff);
        if (dist < f1) {
          f2 = f1;
          f1 = dist;
          bestId = n + g;
        } else if (dist < f2) {
          f2 = dist;
        }
      }
    }

    float edgeDist = f2 - f1;
    float edgeRidge = 1.0 - smoothstep(0.0, 0.14, edgeDist);
    float cellRand = hash22(bestId).x;

    float ptrDist = length(pos - uPointer);
    float causticSpot = exp(-ptrDist / 160.0);
    float isDark = step(0.5, uDark);

    vec3 dFacet = mix(uBaseRgb * 0.86, mix(uBaseRgb, uAccentRgb, 0.16), cellRand);
    vec3 dEdge = mix(mix(uBaseRgb, uAccentRgb, 0.65), mix(uAccentRgb, vec3(1.0), 0.35), causticSpot);
    vec3 darkCol = mix(dFacet, dEdge, edgeRidge * (0.28 + 0.34 * causticSpot));
    darkCol += uAccentRgb * (1.0 - smoothstep(0.0, 0.65, f1)) * causticSpot * 0.10;

    vec3 lFacet = mix(uBaseRgb, mix(uBaseRgb, uAccentRgb, 0.10), cellRand);
    vec3 lEdge = mix(mix(uBaseRgb, uAccentRgb, 0.52), uAccentRgb, causticSpot);
    vec3 lightCol = mix(lFacet, lEdge, edgeRidge * (0.26 + 0.42 * causticSpot));
    lightCol += vec3(1.0) * (1.0 - smoothstep(0.0, 0.6, f1)) * (0.14 + 0.16 * causticSpot);

    vec3 col = mix(lightCol, darkCol, isDark);
    float rim = 1.0 - smoothstep(0.0, 1.6, abs(d));
    vec3 rimCol = mix(mix(uBaseRgb, vec3(1.0), 0.55), mix(uAccentRgb, vec3(1.0), 0.25), isDark);
    col = mix(col, rimCol, rim * 0.42);
    col = clamp(col, 0.0, 1.0);
    result = vec4(col * alpha, alpha);
  }

  fragColor = result;
}
