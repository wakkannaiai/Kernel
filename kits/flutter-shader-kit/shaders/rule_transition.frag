#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

// Universal ADV Rule-Image Scene Transition (万能规则图转场: 百叶窗/水波/毛笔/旋涡/心形/斜切星砂).
// Single return in main() for Windows impellerc safety (#190809).
// 0,1: uSize | 2: uProgress (0 visible .. 1 dissolved out) | 3: uFeather | 4: uRuleKind | 5,6,7: uEdgeRgb
uniform vec2 uSize;
uniform float uProgress;
uniform float uFeather;
uniform float uRuleKind;
uniform vec3 uEdgeRgb;
uniform sampler2D uTexture;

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

void main() {
  vec2 pos = FlutterFragCoord().xy;
  vec2 safeSize = max(uSize, vec2(1.0));
  vec2 uv = pos / safeSize;
  vec4 src = texture(uTexture, clamp(uv, vec2(0.001), vec2(0.999)));

  float aspect = safeSize.x / safeSize.y;
  vec2 p = vec2((uv.x - 0.5) * aspect, uv.y - 0.5);
  float dist = length(p);

  // Rule 0: Horizontal blinds
  float r0 = fract(uv.y * 8.0) * 0.65 + uv.y * 0.35;
  // Rule 1: Radial water ripple
  float r1 = clamp(dist * 0.92 + sin(dist * 24.0) * 0.04, 0.0, 1.0);
  // Rule 2: Ink brush sweep
  float brush = valueNoise(vec2(uv.x * 5.0, uv.y * 28.0)) * 0.22 +
                valueNoise(vec2(uv.x * 12.0, uv.y * 6.0)) * 0.12;
  float r2 = clamp(uv.x * 0.72 + brush, 0.0, 1.0);
  // Rule 3: Clockwise spiral wipe
  float ang = fract((atan(p.x, -p.y) / 6.2831853) + 1.0);
  float r3 = fract(ang + dist * 0.65);
  // Rule 4: Heart / petal bloom
  vec2 hp = p * 1.9;
  hp.y = -hp.y - 0.12;
  float hx = abs(hp.x);
  float heart = length(vec2(hx, hp.y - sqrt(max(hx, 0.0)) * 0.58));
  float r4 = clamp(heart * 0.72, 0.0, 1.0);
  // Rule 5: Diagonal sparkle curtain
  float spark = (hash12(floor(pos / 12.0)) - 0.5) * 0.16;
  float r5 = clamp(uv.x * 0.55 + uv.y * 0.45 + spark, 0.0, 1.0);

  float rule = r0;
  rule = mix(rule, r1, step(0.5, uRuleKind));
  rule = mix(rule, r2, step(1.5, uRuleKind));
  rule = mix(rule, r3, step(2.5, uRuleKind));
  rule = mix(rule, r4, step(3.5, uRuleKind));
  rule = mix(rule, r5, step(4.5, uRuleKind));

  float feather = max(uFeather, 0.04);
  float prog = clamp(uProgress, 0.0, 1.0);
  float threshold = mix(-feather, 1.0 + feather, prog);
  float keepMask = smoothstep(threshold - feather, threshold + feather, rule);
  float edgeGlow = exp(-pow((rule - threshold) / max(feather * 0.65, 0.02), 2.0)) *
                   step(0.01, prog) * step(prog, 0.99);

  vec3 col = src.rgb + uEdgeRgb * edgeGlow * 0.75;
  float alpha = src.a * keepMask;
  col = clamp(col, 0.0, 1.0);

  fragColor = vec4(max(col, vec3(0.0)) * alpha, alpha);
}
