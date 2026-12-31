#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

// Komorebi Sunbeams + Dreamy Bokeh Light Dust (木漏れ日 + 柔焦散景光尘).
// Premultiplied transparent atmospheric overlay for ADV / Galgame scenes.
// 0,1: uSize | 2: uTime | 3: uIntensity | 4: uWarmth | 5: uBokehCount | 6,7,8: uTintRgb
uniform vec2 uSize;
uniform float uTime;
uniform float uIntensity;
uniform float uWarmth;
uniform float uBokehCount;
uniform vec3 uTintRgb;

out vec4 fragColor;

float hash11(float p) {
  p = fract(p * 0.1031);
  p *= p + 33.33;
  p *= p + p;
  return fract(p);
}

void main() {
  vec2 pos = FlutterFragCoord().xy;
  vec2 safeSize = max(uSize, vec2(1.0));
  vec2 uv = pos / safeSize;
  float aspect = safeSize.x / safeSize.y;

  float t = uTime;
  float intensity = clamp(uIntensity, 0.0, 1.5);
  float warmth = clamp(uWarmth, 0.0, 1.0);

  // Diagonal swaying canopy light shafts (Komorebi)
  float rayCoord = uv.x * 1.1 + uv.y * 0.45;
  float sway = sin(t * 0.45) * 0.028;
  float shaftA = pow(max(0.0, sin((rayCoord + sway) * 14.0)), 4.0);
  float shaftB = pow(max(0.0, cos((rayCoord - sway * 0.7) * 9.5 + 1.2)), 5.0);
  float topMask = smoothstep(1.05, 0.05, uv.y) * smoothstep(-0.08, 0.45, uv.x);
  float shafts = (shaftA * 0.58 + shaftB * 0.42) * topMask * (0.28 + 0.32 * warmth);

  // Soft drifting circular bokeh light orbs (constant 10-orb loop)
  float bokehAcc = 0.0;
  float maxOrbs = clamp(uBokehCount, 2.0, 10.0);
  for (int i = 0; i < 10; i++) {
    float fi = float(i);
    float orbOn = step(fi, maxOrbs - 0.5);
    float seedX = hash11(fi * 17.3 + 1.7);
    float seedY = hash11(fi * 29.1 + 4.2);
    float speed = 0.022 + hash11(fi * 7.9) * 0.032;
    vec2 center = vec2(
      fract(seedX + sin(t * 0.25 + fi) * 0.035),
      fract(seedY - t * speed + 2.0)
    );
    float radius = 0.038 + hash11(fi * 13.7 + 9.0) * 0.058;
    vec2 delta = vec2((uv.x - center.x) * aspect, uv.y - center.y);
    float d = length(delta);
    float core = 1.0 - smoothstep(radius * 0.25, radius, d);
    float rim = (1.0 - smoothstep(radius * 0.72, radius, d)) * smoothstep(radius * 0.45, radius * 0.85, d);
    float twinkle = 0.6 + 0.4 * sin(t * (1.2 + seedX * 1.4) + fi * 2.1);
    bokehAcc += (core * 0.38 + rim * 0.55) * twinkle * orbOn;
  }

  vec3 warmCol = mix(uTintRgb, vec3(1.0, 0.90, 0.68), 0.58);
  vec3 coolCol = mix(uTintRgb, vec3(0.76, 0.90, 1.0), 0.55);
  vec3 lightRgb = mix(coolCol, warmCol, warmth);

  float alpha = clamp((shafts + bokehAcc * 0.42) * intensity, 0.0, 0.78);
  vec3 outCol = clamp(lightRgb * (1.05 + 0.2 * shafts), 0.0, 1.0);
  fragColor = vec4(max(outCol, vec3(0.0)) * alpha, alpha);
}
