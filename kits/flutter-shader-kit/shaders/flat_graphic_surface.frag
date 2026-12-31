#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

// Flat Illustration / Bristol Card Surface (平涂插画表面).
// 0,1: uSize | 2,3: uPointer | 4,5,6: uBaseRgb | 7,8,9: uTintRgb | 10,11,12: uOutlineRgb
uniform vec2 uSize;
uniform vec2 uPointer;
uniform vec3 uBaseRgb;
uniform vec3 uTintRgb;
uniform vec3 uOutlineRgb;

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

  float r = min(10.0, min(safeSize.x, safeSize.y) * 0.22);
  float d = sdRoundedBox(pos - safeSize * 0.5, safeSize * 0.5 - vec2(1.0), r);
  float mask = 1.0 - smoothstep(-0.4, 0.85, d);

  // Clean dual-tone diagonal flat wash with zero metallic bevel
  float diag = clamp(uv.x * 0.55 + uv.y * 0.45, 0.0, 1.0);
  vec3 fill = mix(uBaseRgb, uTintRgb, diag * 0.28);

  // Subtle decorative bottom-right flat corner graphic band
  float cornerBand = smoothstep(0.62, 0.635, uv.x * 0.55 + uv.y * 0.45);
  fill = mix(fill, mix(fill, uTintRgb, 0.20), cornerBand);

  // Gentle Bristol paper tooth (prevents sterile digital flat plastic look)
  float tooth = (hash12(floor(pos * 0.85)) - 0.5) * 0.032;
  float fiber = (hash12(vec2(floor(pos.x * 0.18), floor(pos.y * 1.1))) - 0.5) * 0.016;
  fill += vec3(tooth + fiber);

  // Subtle pointer air blush
  vec2 ptrUv = clamp(uPointer / safeSize, vec2(-0.5), vec2(1.5));
  float blush = exp(-pow(length((uv - ptrUv) * vec2(1.0, 1.15)) * 2.2, 2.0)) * 0.06;
  fill = mix(fill, vec3(1.0), blush);

  // Crisp inner air hairline and colored lineart outer contour (never dead black)
  float innerRim = (1.0 - smoothstep(0.0, 1.4, abs(d + 3.0)));
  fill = mix(fill, mix(fill, vec3(1.0), 0.52), innerRim * 0.48);

  float outline = 1.0 - smoothstep(0.0, 1.65, abs(d + 0.6));
  vec3 col = mix(fill, uOutlineRgb, outline);
  col = clamp(col, 0.0, 1.0);

  fragColor = vec4(max(col, vec3(0.0)) * mask, mask);
}
