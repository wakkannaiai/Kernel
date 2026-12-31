#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

// 0,1: uSize | 2: uTime | 3: uIntensity | 4: uDark | 5..7: uAccent
uniform vec2 uSize;
uniform float uTime;
uniform float uIntensity;
uniform float uDark;
uniform vec3 uAccent;
uniform sampler2D uTexture;

out vec4 fragColor;

float hash11(float p) {
  p = fract(p * 0.1031);
  p *= p + 33.33;
  p *= p + p;
  return fract(p);
}

vec2 clampUv(vec2 uv) {
  return clamp(uv, vec2(0.001), vec2(0.999));
}

void main() {
  vec2 pos = FlutterFragCoord().xy;
  vec2 safeSize = max(uSize, vec2(1.0));
  vec2 uv = pos / safeSize;

  float k = clamp(uIntensity, 0.0, 1.5);
  vec4 result = texture(uTexture, clampUv(uv));

  if (k > 0.001) {
    float sliceId = floor(uv.y * 18.0);
    float timeStep = floor(uTime * 11.0);
    float rand = hash11(sliceId * 13.7 + timeStep * 41.3);
    float activeSlice = step(0.84, rand) * (hash11(sliceId + timeStep * 7.1) - 0.5);
    float xShift = activeSlice * 0.045 * k;

    float burst = pow(max(0.0, sin(uTime * 2.1)), 6.0);
    float split = (0.0038 + 0.0075 * burst) * k;

    vec2 uvBase = clampUv(uv + vec2(xShift, 0.0));
    float rCh = texture(uTexture, clampUv(uvBase + vec2(split, 0.0))).r;
    float gCh = texture(uTexture, uvBase).g;
    float bCh = texture(uTexture, clampUv(uvBase - vec2(split, 0.0))).b;
    float aCh = texture(uTexture, uvBase).a;
    vec3 col = vec3(rCh, gCh, bCh);

    float scanline = 1.0 - (0.5 + 0.5 * sin(pos.y * 1.85)) * mix(0.08, 0.16, step(0.5, uDark)) * k;
    col *= scanline;

    float barY = fract(uTime * 0.28);
    float scanBar = exp(-pow((uv.y - barY) * 16.0, 2.0)) * 0.20 * k * aCh;
    col += uAccent * scanBar;

    result = vec4(clamp(col, 0.0, 1.0), aCh);
  }

  fragColor = result;
}
