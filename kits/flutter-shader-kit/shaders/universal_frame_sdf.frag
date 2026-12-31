#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

// Universal Parametric Frame SDF Surface (Linear sRGB + Gooch rim bevel + double hairline).
// 0,1: uSize | 2,3: uPointer | 4,5,6: uBaseRgb | 7,8,9: uAccentRgb | 10,11,12: uOutlineRgb
// 13: uShapeKind (0=round, 1=squircle, 2=bevel, 3=scoop, 4=notch, 5=scallop)
// 14: uCornerRadius | 15: uDoubleHairline (0/1) | 16: uStrokeWidth
uniform vec2 uSize;
uniform vec2 uPointer;
uniform vec3 uBaseRgb;
uniform vec3 uAccentRgb;
uniform vec3 uOutlineRgb;
uniform float uShapeKind;
uniform float uCornerRadius;
uniform float uDoubleHairline;
uniform float uStrokeWidth;

out vec4 fragColor;

vec3 toLinear(vec3 c) {
  return pow(max(c, vec3(0.0001)), vec3(2.2));
}

vec3 toSrgb(vec3 c) {
  return pow(max(c, vec3(0.0001)), vec3(1.0 / 2.2));
}

float sdBox(vec2 p, vec2 b) {
  vec2 d = abs(p) - b;
  return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}

float sdRoundBox(vec2 p, vec2 b, float r) {
  vec2 q = abs(p) - b + vec2(r);
  return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r;
}

float sdSquircleBox(vec2 p, vec2 b, float r) {
  vec2 q = abs(p) - b + vec2(r);
  vec2 m = max(q, vec2(0.0001));
  float dist = pow(pow(m.x, 2.4) + pow(m.y, 2.4), 1.0 / 2.4);
  return min(max(q.x, q.y), 0.0) + dist - r;
}

float sdChamferBox(vec2 p, vec2 b, float c) {
  vec2 d = abs(p) - b;
  float box = max(d.x, d.y);
  float oct = (abs(p.x) + abs(p.y) - (b.x + b.y - c)) * 0.70710678;
  return max(box, oct);
}

float evalFrameSdf(vec2 p, vec2 b, float r, float kind) {
  float dRound = sdRoundBox(p, b, r);
  float dSquircle = sdSquircleBox(p, b, r);
  float dBevel = sdChamferBox(p, b, r);
  float dBox = sdBox(p, b);
  float dScoop = max(dBox, -(length(abs(p) - b) - r));
  float dNotch = max(dBox, -sdBox(abs(p) - b, vec2(r)));

  vec2 ap = abs(p) - (b - vec2(r));
  float edgeX = 0.5 + 0.5 * cos(p.x * 6.28318 / 12.0);
  float edgeY = 0.5 + 0.5 * cos(p.y * 6.28318 / 12.0);
  float blend = smoothstep(-2.0, 2.0, ap.x - ap.y);
  float wave = (mix(edgeX, edgeY, blend) - 0.5) * 3.2;
  float dScallop = sdRoundBox(p, b - vec2(2.2), max(r - 2.0, 2.0)) + wave;

  float d = dRound;
  d = mix(d, dSquircle, step(0.5, kind));
  d = mix(d, dBevel, step(1.5, kind));
  d = mix(d, dScoop, step(2.5, kind));
  d = mix(d, dNotch, step(3.5, kind));
  d = mix(d, dScallop, step(4.5, kind));
  return d;
}

void main() {
  vec2 pos = FlutterFragCoord().xy;
  vec2 safeSize = max(uSize, vec2(1.0));
  vec2 uv = pos / safeSize;

  vec3 baseLin = toLinear(uBaseRgb);
  vec3 accentLin = toLinear(uAccentRgb);
  vec3 outlineLin = toLinear(uOutlineRgb);

  float stroke = clamp(uStrokeWidth, 0.75, 4.0);
  float r = clamp(uCornerRadius, 0.0, min(safeSize.x, safeSize.y) * 0.44);
  vec2 halfExt = max(safeSize * 0.5 - vec2(stroke + 0.8), vec2(2.0));
  float d = evalFrameSdf(pos - safeSize * 0.5, halfExt, r, uShapeKind);
  float mask = 1.0 - smoothstep(-0.5, 0.85, d);

  // Clean interior surface with subtle directional sheen
  vec2 ptrUv = clamp(uPointer / safeSize, vec2(-0.5), vec2(1.5));
  float tlBias = clamp((1.0 - uv.x) * 0.52 + (1.0 - uv.y) * 0.48, 0.0, 1.0);
  float sheen = exp(-dot(uv - ptrUv, uv - ptrUv) * 5.0) * 0.055;
  vec3 fillLin = mix(baseLin * vec3(0.96, 0.975, 1.0), baseLin + vec3(0.025, 0.022, 0.018), tlBias);
  fillLin = mix(fillLin, vec3(1.0), sheen);

  // Gooch warm top-left / cool bottom-right outer rim stroke
  float outerLine = 1.0 - smoothstep(0.0, stroke + 0.45, abs(d + stroke * 0.5));
  vec3 warmStroke = mix(outlineLin, accentLin, 0.34) + vec3(0.06, 0.052, 0.04);
  vec3 coolStroke = outlineLin * vec3(0.92, 0.96, 1.0);
  vec3 rimLin = mix(coolStroke, warmStroke, tlBias);
  vec3 colLin = mix(fillLin, rimLin, outerLine * 0.94);

  // Optional inner hairline rule inset 5.5px inside the outer frame
  float innerLine = (1.0 - smoothstep(0.0, 1.0, abs(d + stroke + 5.5))) * step(0.5, uDoubleHairline);
  colLin = mix(colLin, mix(outlineLin, accentLin, 0.45), innerLine * 0.62);

  vec3 col = clamp(toSrgb(clamp(colLin, 0.0, 1.0)), 0.0, 1.0);
  fragColor = vec4(max(col, vec3(0.0)) * mask, mask);
}
