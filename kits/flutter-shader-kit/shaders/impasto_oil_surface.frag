#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

// Thick Impasto Oil Surface (厚涂刮刀肌理: 无硬描边 + 颜料堆脊湿润高光 + 画布纹).
// 0,1: uSize | 2,3: uPointer | 4,5,6: uWarmRgb | 7,8,9: uCoolRgb
// 10: uRidgeStrength | 11: uCanvasStrength | 12: uTime
uniform vec2 uSize;
uniform vec2 uPointer;
uniform vec3 uWarmRgb;
uniform vec3 uCoolRgb;
uniform float uRidgeStrength;
uniform float uCanvasStrength;
uniform float uTime;

out vec4 fragColor;

float hash12(vec2 p) {
  vec3 p3 = fract(vec3(p.xyx) * 0.1031);
  p3 += dot(p3, p3.yzx + 33.33);
  return fract((p3.x + p3.y) * p3.z);
}

float valueNoise(vec2 p) {
  vec2 i = floor(p);
  vec2 f = fract(p);
  vec2 u = f * f * (3.0 - 2.0 * f);
  return mix(
    mix(hash12(i), hash12(i + vec2(1.0, 0.0)), u.x),
    mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), u.x),
    u.y
  );
}

float paintHeight(vec2 pos) {
  vec2 pA = mat2(0.84, -0.54, 0.54, 0.84) * pos;
  vec2 pB = mat2(0.95, 0.31, -0.31, 0.95) * pos;
  float knifeA = valueNoise(vec2(pA.x * 0.024, pA.y * 0.14));
  float knifeB = valueNoise(vec2(pB.x * 0.036, pB.y * 0.22) + vec2(7.3, 2.1));
  float bristle = valueNoise(vec2(pA.x * 0.09, pA.y * 0.72));
  // Sharpen ridges like palette-knife oil peaks
  return pow(knifeA * 0.52 + knifeB * 0.32 + bristle * 0.16, 1.35);
}

float sdRoundedBox(vec2 p, vec2 b, float r) {
  vec2 q = abs(p) - b + vec2(r);
  return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r;
}

void main() {
  vec2 pos = FlutterFragCoord().xy;
  vec2 safeSize = max(uSize, vec2(1.0));
  vec2 uv = pos / safeSize;

  // Slightly organic painterly edge (no sterile hard outline)
  float edgeJit = (paintHeight(pos * 1.1) - 0.5) * 2.4;
  float r = min(8.0, min(safeSize.x, safeSize.y) * 0.18);
  float d = sdRoundedBox(pos - safeSize * 0.5, safeSize * 0.5 - vec2(2.2), r) + edgeJit;
  float mask = 1.0 - smoothstep(-0.6, 1.2, d);

  // Finite-difference normal map derived from simulated paint ridges
  float eps = 2.0;
  float hC = paintHeight(pos);
  float hX = paintHeight(pos + vec2(eps, 0.0));
  float hY = paintHeight(pos + vec2(0.0, eps));
  float ridgeK = clamp(uRidgeStrength, 0.0, 2.0) * 3.4;
  vec3 normal = normalize(vec3((hC - hX) * ridgeK, (hC - hY) * ridgeK, 1.0));

  vec2 ptrSafe = clamp(uPointer, vec2(-safeSize.x), safeSize * 2.0);
  vec3 lightDir = normalize(vec3(clamp((ptrSafe - pos) / 240.0, vec2(-1.2), vec2(1.2)), 1.0));
  vec3 halfVec = normalize(lightDir + vec3(0.0, 0.0, 1.0));

  float diff = clamp(dot(normal, lightDir), 0.0, 1.0);
  float wetSpec = pow(max(dot(normal, halfVec), 0.0), 18.0);

  // Warm-light / cool-shadow painterly hue shift across paint peaks and troughs
  float hueMix = clamp(uv.x * -0.35 + uv.y * -0.45 + 0.72 + (hC - 0.45) * 0.55 + diff * 0.35, 0.0, 1.0);
  vec3 oilCol = mix(uCoolRgb, uWarmRgb, hueMix);
  oilCol *= 0.84 + 0.28 * diff;
  oilCol += mix(uWarmRgb, vec3(1.0, 0.98, 0.94), 0.72) * wetSpec * 0.36;

  // Exposed coarse linen canvas weave in thin paint valleys
  float valleyMask = 1.0 - smoothstep(0.18, 0.56, hC);
  float weave = (sin(pos.x * 1.15) * 0.5 + 0.5) * 0.5 + (sin(pos.y * 1.15) * 0.5 + 0.5) * 0.5;
  oilCol += (weave - 0.5) * 0.11 * valleyMask * clamp(uCanvasStrength, 0.0, 1.5);

  float breath = sin(uTime * 0.4) * 0.01;
  oilCol = clamp(oilCol + vec3(breath), 0.0, 1.0);

  fragColor = vec4(max(oilCol, vec3(0.0)) * mask, mask);
}
