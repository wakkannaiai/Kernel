#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

// Hand-Drawn Sketchbook / Wobbly Ink Contour Card Surface (Linear sRGB + dynamic line weight).
// 0,1: uSize | 2,3: uPointer | 4,5,6: uBaseRgb | 7,8,9: uAccentRgb | 10,11,12: uOutlineRgb
uniform vec2 uSize;
uniform vec2 uPointer;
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

  vec3 baseLin = toLinear(uBaseRgb);
  vec3 accentLin = toLinear(uAccentRgb);
  vec3 outlineLin = toLinear(uOutlineRgb);

  // Multi-harmonic organic wobble along the pen contour
  float wobA = sin(pos.x * 0.085 + pos.y * 0.04) * 1.15 + sin(pos.y * 0.11 - pos.x * 0.03) * 0.85;
  float wobB = sin(pos.x * 0.065 - pos.y * 0.09 + 1.7) * 1.05 + cos(pos.y * 0.08 + pos.x * 0.05) * 0.75;

  float r = min(11.0, min(safeSize.x, safeSize.y) * 0.22);
  float dPrimary = sdRoundedBox(pos - safeSize * 0.5, safeSize * 0.5 - vec2(3.6), r) + wobA * 0.75;
  float dGhost = sdRoundedBox(pos - safeSize * 0.5, safeSize * 0.5 - vec2(4.2), r) + wobB * 0.85;
  float mask = 1.0 - smoothstep(-0.6, 0.8, min(dPrimary, dGhost));

  // Uncoated sketchbook tooth
  float tooth = (hash12(floor(pos * 0.8)) - 0.5) * 0.020;
  vec3 fillLin = max(baseLin + vec3(tooth), vec3(0.0));

  // Subtle diagonal pencil hatch tucked only near shaded lower-right rim margin
  vec2 hPos = mat2(0.7071, -0.7071, 0.7071, 0.7071) * pos;
  float hatchLine = 1.0 - smoothstep(0.16, 0.42, abs(fract(hPos.y / 6.5) - 0.5) * 2.0);
  float hatchRegion = smoothstep(0.55, 0.92, uv.x * 0.55 + uv.y * 0.45) * (1.0 - smoothstep(0.0, 12.0, -dPrimary));
  fillLin = mix(fillLin, outlineLin, hatchLine * hatchRegion * 0.14);

  // Soft marker wash highlight responsive to cursor
  vec2 ptrUv = clamp(uPointer / safeSize, vec2(-0.5), vec2(1.5));
  float wash = exp(-dot(uv - ptrUv, uv - ptrUv) * 6.5) * 0.055;
  fillLin = mix(fillLin, accentLin, wash);

  // Dynamic anime/sketch line-weight tapering: thicker near corner occlusion, finer on lit spans
  float cornerDist = min(uv.x, 1.0 - uv.x) + min(uv.y, 1.0 - uv.y);
  float occlusionWeight = 1.0 + (1.0 - smoothstep(0.06, 0.28, cornerDist)) * 0.55;
  float shadeBias = smoothstep(0.15, 0.95, uv.x * 0.45 + uv.y * 0.55);
  float mainWidth = mix(1.05, 1.55, shadeBias) * occlusionWeight;

  float strokeMain = 1.0 - smoothstep(0.0, mainWidth, abs(dPrimary + 0.5));
  float strokeSecond = (1.0 - smoothstep(0.0, 1.1, abs(dGhost + 0.8))) * 0.42;
  vec3 colLin = mix(fillLin, outlineLin, clamp(strokeMain * 0.88 + strokeSecond, 0.0, 1.0));
  vec3 col = clamp(toSrgb(clamp(colLin, 0.0, 1.0)), 0.0, 1.0);

  fragColor = vec4(max(col, vec3(0.0)) * mask, mask);
}
