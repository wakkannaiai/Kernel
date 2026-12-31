#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

// Semi-Impasto Painterly Surface (半厚涂 / 伪厚涂: 锐利外色线 + 软硬虚实刷毛过渡).
// 0,1: uSize | 2,3: uPointer | 4,5,6: uBaseRgb | 7,8,9: uBounceRgb | 10,11,12: uOutlineRgb
uniform vec2 uSize;
uniform vec2 uPointer;
uniform vec3 uBaseRgb;
uniform vec3 uBounceRgb;
uniform vec3 uOutlineRgb;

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

  // 38-deg directional flat-bristle brush grain
  vec2 bRot = mat2(0.788, -0.616, 0.616, 0.788) * pos;
  float bristle = valueNoise(vec2(bRot.x * 0.035, bRot.y * 0.42)) * 0.65 +
                  valueNoise(vec2(bRot.x * 0.09, bRot.y * 0.92)) * 0.35;
  float brushEdge = (bristle - 0.5) * 0.16;

  // Lost-and-found shading: softer transition in shadow, firmer on lit ridge
  vec2 ptrUv = clamp(uPointer / safeSize, vec2(-0.4), vec2(1.4));
  float keyDist = length((uv - ptrUv) * vec2(1.05, 1.2));
  float litGrad = smoothstep(1.05, 0.08, keyDist + brushEdge);
  float crispStep = smoothstep(0.46, 0.56, uv.x * -0.45 + uv.y * -0.55 + 0.82 + brushEdge * 0.6);

  vec3 warmLit = mix(uBaseRgb, vec3(1.0, 0.97, 0.92), 0.20);
  vec3 coolShadow = mix(uBaseRgb, uBounceRgb * 0.52, 0.34);
  vec3 col = mix(coolShadow, uBaseRgb, mix(litGrad, crispStep, 0.42));
  col = mix(col, warmLit, litGrad * 0.48);

  // Soft bristle highlights along brush ridge + complementary bounce light rim
  float bSpec = smoothstep(0.60, 0.88, bristle) * litGrad * 0.11;
  col += vec3(bSpec);
  float bounceRim = smoothstep(0.55, 0.98, uv.y * 0.6 + uv.x * 0.4) * (1.0 - smoothstep(-2.0, -14.0, d));
  col = mix(col, uBounceRgb, bounceRim * 0.28);

  // Crisp colored outer lineart preserved (defining semi-impasto vs pure impasto)
  float outline = 1.0 - smoothstep(0.0, 1.65, abs(d + 0.65));
  col = mix(col, uOutlineRgb, outline);
  col = clamp(col, 0.0, 1.0);

  fragColor = vec4(max(col, vec3(0.0)) * mask, mask);
}
