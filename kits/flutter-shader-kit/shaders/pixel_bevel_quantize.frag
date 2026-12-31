#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

// Retro 8-bit / 16-bit Pixel Bevel Quantize Card Surface (Linear sRGB + Gooch stepped bevels).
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

// Pure-float 4x4 Bayer threshold (no bitwise operators for SkSL Web safety)
float bayer4x4(vec2 cell) {
  vec2 c = mod(floor(cell), 4.0);
  vec2 c0 = mod(c, 2.0);
  vec2 c1 = floor(c * 0.5);
  float b0 = abs(c0.x - c0.y) * 2.0 + c0.y;
  float b1 = abs(c1.x - c1.y) * 2.0 + c1.y;
  return (b0 * 4.0 + b1 + 0.5) / 16.0;
}

void main() {
  vec2 pos = FlutterFragCoord().xy;
  vec2 safeSize = max(uSize, vec2(1.0));
  vec3 baseLin = toLinear(uBaseRgb);
  vec3 accentLin = toLinear(uAccentRgb);
  vec3 outlineLin = toLinear(uOutlineRgb);

  float px = 4.0;
  vec2 qPos = floor(pos / px) * px;
  vec2 qSize = max(floor(safeSize / px) * px, vec2(px * 4.0));

  // Cut out 1 stepped pixel cell at all four corners for authentic retro frame
  float ix = floor(pos.x / px);
  float iy = floor(pos.y / px);
  float maxIx = max(floor(safeSize.x / px) - 1.0, 0.0);
  float maxIy = max(floor(safeSize.y / px) - 1.0, 0.0);
  float onXEdge = step(ix, 0.5) + step(maxIx - 0.5, ix);
  float onYEdge = step(iy, 0.5) + step(maxIy - 0.5, iy);
  float cornerCut = step(1.5, onXEdge + onYEdge);
  float mask = 1.0 - cornerCut;

  // Inner stepped pixel bevel rings
  float distEdge = min(min(ix, maxIx - ix), min(iy, maxIy - iy));
  float outerBorder = 1.0 - step(0.5, distEdge);
  float innerBevel = step(0.5, distEdge) * (1.0 - step(1.5, distEdge));

  float isTopLeft = step(0.5, (1.0 - step(1.5, iy)) + (1.0 - step(1.5, ix)));
  float isBotRight = step(0.5, step(maxIy - 1.5, iy) + step(maxIx - 1.5, ix));

  // Ordered Bayer dither along top/bottom gradient bands in Linear sRGB
  vec2 uv = qPos / qSize;
  float band = clamp(max(0.0, 0.24 - uv.y) + max(0.0, uv.y - 0.76), 0.0, 0.24) / 0.24;
  float threshold = bayer4x4(pos / px);
  float ditherHit = step(threshold, band * 0.42);

  vec3 fillLin = mix(baseLin, accentLin, ditherHit * 0.16);
  vec2 ptrUv = clamp(uPointer / safeSize, vec2(-0.5), vec2(1.5));
  float pGlow = exp(-dot(uv - ptrUv, uv - ptrUv) * 8.0) * 0.06;
  fillLin = mix(fillLin, vec3(1.0), pGlow);

  // Gooch warm top-left bevel & cool bottom-right bevel
  vec3 lightStepLin = mix(baseLin, mix(accentLin, vec3(1.0), 0.58), 0.42);
  vec3 darkStepLin = mix(baseLin, outlineLin, 0.54) * vec3(0.92, 0.96, 1.0);
  vec3 bevelLin = mix(fillLin, darkStepLin, isBotRight * 0.85);
  bevelLin = mix(bevelLin, lightStepLin, isTopLeft * (1.0 - isBotRight * 0.5) * 0.85);

  vec3 colLin = mix(fillLin, bevelLin, innerBevel);
  colLin = mix(colLin, outlineLin, outerBorder);
  vec3 col = clamp(toSrgb(clamp(colLin, 0.0, 1.0)), 0.0, 1.0);

  fragColor = vec4(max(col, vec3(0.0)) * mask, mask);
}
