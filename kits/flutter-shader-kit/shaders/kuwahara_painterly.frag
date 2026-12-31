#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

// Compact Web CanvasKit / SkSL-safe 4-quadrant × 5-tap Kuwahara oil-paint filter.
// 0,1: uSize | 2: uBrushRadius (1.0..4.5 px) | 3: uStrength (0..1) | 4: uCanvasTooth (0..1)
uniform vec2 uSize;
uniform float uBrushRadius;
uniform float uStrength;
uniform float uCanvasTooth;
uniform sampler2D uTexture;

out vec4 fragColor;

vec2 clampUv(vec2 uv) {
  return clamp(uv, vec2(0.001), vec2(0.999));
}

float luma(vec3 c) {
  return dot(c, vec3(0.2126, 0.7152, 0.0722));
}

// Evaluates one quadrant's 5-tap mean RGB and luminance variance.
vec4 sampleQuadrant(vec2 uv, vec2 texel, vec2 dir) {
  vec3 c0 = texture(uTexture, clampUv(uv)).rgb;
  vec3 c1 = texture(uTexture, clampUv(uv + dir * texel * vec2(0.55, 0.0))).rgb;
  vec3 c2 = texture(uTexture, clampUv(uv + dir * texel * vec2(0.0, 0.55))).rgb;
  vec3 c3 = texture(uTexture, clampUv(uv + dir * texel * vec2(0.55, 0.55))).rgb;
  vec3 c4 = texture(uTexture, clampUv(uv + dir * texel * vec2(1.0, 1.0))).rgb;

  vec3 mean = (c0 + c1 + c2 + c3 + c4) * 0.2;
  float l0 = luma(c0);
  float l1 = luma(c1);
  float l2 = luma(c2);
  float l3 = luma(c3);
  float l4 = luma(c4);
  float lMean = (l0 + l1 + l2 + l3 + l4) * 0.2;
  float var = ((l0 - lMean) * (l0 - lMean) +
               (l1 - lMean) * (l1 - lMean) +
               (l2 - lMean) * (l2 - lMean) +
               (l3 - lMean) * (l3 - lMean) +
               (l4 - lMean) * (l4 - lMean)) * 0.2;
  return vec4(mean, var);
}

void main() {
  vec2 pos = FlutterFragCoord().xy;
  vec2 safeSize = max(uSize, vec2(1.0));
  vec2 uv = pos / safeSize;
  vec2 baseUv = clampUv(uv);
  vec4 base = texture(uTexture, baseUv);

  float r = clamp(uBrushRadius, 0.5, 5.0);
  vec2 texel = r / safeSize;

  vec4 q0 = sampleQuadrant(uv, texel, vec2(-1.0, -1.0));
  vec4 q1 = sampleQuadrant(uv, texel, vec2(1.0, -1.0));
  vec4 q2 = sampleQuadrant(uv, texel, vec2(-1.0, 1.0));
  vec4 q3 = sampleQuadrant(uv, texel, vec2(1.0, 1.0));

  vec3 bestCol = q0.rgb;
  float bestVar = q0.a;
  float pick1 = step(q1.a, bestVar);
  bestCol = mix(bestCol, q1.rgb, pick1);
  bestVar = min(bestVar, q1.a);
  float pick2 = step(q2.a, bestVar);
  bestCol = mix(bestCol, q2.rgb, pick2);
  bestVar = min(bestVar, q2.a);
  float pick3 = step(q3.a, bestVar);
  bestCol = mix(bestCol, q3.rgb, pick3);

  // Subtle woven linen canvas tooth catching painted dabs
  float weaveX = sin(pos.x * 0.92 + sin(pos.y * 0.14) * 0.4);
  float weaveY = sin(pos.y * 0.92 + sin(pos.x * 0.14) * 0.4);
  float tooth = (weaveX * weaveY) * 0.045 * clamp(uCanvasTooth, 0.0, 1.0);

  vec3 outCol = mix(base.rgb, clamp(bestCol + vec3(tooth), 0.0, 1.0), clamp(uStrength, 0.0, 1.0));
  outCol = clamp(outCol, 0.0, 1.0);

  fragColor = vec4(max(outCol, vec3(0.0)) * base.a, base.a);
}
