#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

// 0,1: uSize | 2,3: uCenter | 4: uProgress (0..1) | 5: uAmplitude | 6..8: uAccent
uniform vec2 uSize;
uniform vec2 uCenter;
uniform float uProgress;
uniform float uAmplitude;
uniform vec3 uAccent;
uniform sampler2D uTexture;

out vec4 fragColor;

vec2 clampUv(vec2 uv) {
  return clamp(uv, vec2(0.001), vec2(0.999));
}

void main() {
  vec2 pos = FlutterFragCoord().xy;
  vec2 safeSize = max(uSize, vec2(1.0));
  vec2 uv = pos / safeSize;
  float p = clamp(uProgress, 0.0, 1.0);

  vec4 result = texture(uTexture, clampUv(uv));
  if (p > 0.001 && p < 0.999) {
    float maxRadius = length(safeSize) * 0.95;
    float waveRadius = p * maxRadius;
    vec2 delta = pos - uCenter;
    float dist = length(delta);
    vec2 dir = dist > 0.0001 ? delta / dist : vec2(0.0);

    float bandWidth = 42.0;
    float ringDist = dist - waveRadius;
    float envelope = exp(-pow(ringDist / bandWidth, 2.0)) * (1.0 - p);
    float ripple = sin(ringDist * 0.22) * envelope;

    vec2 offset = dir * ripple * uAmplitude * 18.0 / safeSize;
    vec2 disp = dir * envelope * 0.008 * (1.0 - p);

    float rCh = texture(uTexture, clampUv(uv + offset + disp)).r;
    float gCh = texture(uTexture, clampUv(uv + offset)).g;
    float bCh = texture(uTexture, clampUv(uv + offset - disp)).b;
    float aCh = texture(uTexture, clampUv(uv + offset)).a;

    float crest = exp(-pow(ringDist / 11.0, 2.0)) * (1.0 - p) * 0.42;
    vec3 col = clamp(vec3(rCh, gCh, bCh) + mix(uAccent, vec3(1.0), 0.35) * crest * aCh, 0.0, 1.0);
    result = vec4(col, aCh);
  }

  fragColor = result;
}
