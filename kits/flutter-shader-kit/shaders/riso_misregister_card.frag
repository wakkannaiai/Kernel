#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

// Neo-Brutalist Risograph Misregister Card Surface (Linear sRGB soy-ink overprint).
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

float sdBox(vec2 p, vec2 b) {
  vec2 d = abs(p) - b;
  return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}

void main() {
  vec2 pos = FlutterFragCoord().xy;
  vec2 safeSize = max(uSize, vec2(1.0));
  vec2 uv = pos / safeSize;

  vec3 baseLin = toLinear(uBaseRgb);
  vec3 accentLin = toLinear(uAccentRgb);
  vec3 outlineLin = toLinear(uOutlineRgb);

  // Main print plate inset slightly so offset misregistered shadow plate stays crisp
  vec2 ptrUv = clamp(uPointer / safeSize, vec2(-0.5), vec2(1.5));
  vec2 dynShift = vec2(3.5, 3.5) + (ptrUv - 0.5) * 1.6;

  float dMain = sdBox(pos - (safeSize * 0.5 - vec2(1.5)), safeSize * 0.5 - vec2(3.5));
  float dAccent = sdBox(pos - (safeSize * 0.5 - vec2(1.5) + dynShift), safeSize * 0.5 - vec2(3.5));

  float mainMask = 1.0 - smoothstep(-0.4, 0.6, dMain);
  float accentMask = 1.0 - smoothstep(-0.4, 0.6, dAccent);
  float mask = max(mainMask, accentMask);

  // Uncoated stencil paper tooth
  float tooth = (hash12(floor(pos * 0.85)) - 0.5) * 0.032;
  float inkSpeck = step(0.92, hash12(floor(pos * 0.65))) * 0.04;

  // 30-degree halftone corner screen strictly tucked near bottom-right corner
  vec2 rotPos = mat2(0.866, -0.5, 0.5, 0.866) * pos;
  vec2 htCell = fract(rotPos / 7.5) - 0.5;
  float cornerWeight = smoothstep(0.58, 1.05, uv.x * 0.65 + uv.y * 0.55);
  float dotRadius = 0.28 * cornerWeight;
  float htDot = 1.0 - smoothstep(dotRadius - 0.06, dotRadius + 0.06, length(htCell));

  // Authentic Risograph translucent soy-ink multiply overprint in Linear sRGB
  vec3 overprint = baseLin * mix(vec3(1.0), clamp(accentLin * 1.05, 0.08, 1.0), htDot * 0.34);
  vec3 mainFillLin = max(overprint + vec3(tooth), vec3(0.0));

  // Crisp misregistered secondary ink border line inside plate
  float innerMis = 1.0 - smoothstep(0.0, 1.25, abs(dAccent + 1.0));
  mainFillLin = mainFillLin * mix(vec3(1.0), clamp(accentLin, 0.10, 1.0), innerMis * 0.55 * mainMask);

  // Bold neo-brutalist main outline
  float outline = 1.0 - smoothstep(0.0, 1.9, abs(dMain + 0.4));
  vec3 mainColLin = mix(mainFillLin, outlineLin, outline);

  // Offset solid accent shadow plate behind main card
  vec3 plateColLin = max(accentLin * (1.0 - inkSpeck * 0.6), vec3(0.0));
  vec3 colLin = mix(plateColLin, mainColLin, mainMask);
  vec3 col = clamp(toSrgb(clamp(colLin, 0.0, 1.0)), 0.0, 1.0);

  fragColor = vec4(max(col, vec3(0.0)) * mask, mask);
}
