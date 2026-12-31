#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

// One Jump Flood Algorithm (JFA+1) propagation pass over an 8-bit relative-offset seed buffer.
// Run steps [32, 16, 8, 4, 2, 1, 1] (or [16, 8, 4, 2, 1, 1] for smaller padding) for exact SDF.
// Uniforms: 0,1: uSize (texel dims) | 2: uStep (texels) | sampler 0: uJfa
uniform vec2 uSize;
uniform float uStep;
uniform sampler2D uJfa;

out vec4 fragColor;

float encOff(float d) {
  return clamp(floor(d * 2.0 + 127.5) / 255.0, 1.0 / 255.0, 253.0 / 255.0);
}

float decOff(float v) {
  return (v * 255.0 - 127.0) * 0.5;
}

void main() {
  vec2 safeSize = max(uSize, vec2(1.0));
  vec2 p = floor(FlutterFragCoord().xy);

  vec4 centerData = texture(uJfa, clamp((p + 0.5) / safeSize, vec2(0.0001), vec2(0.9999)));
  float origAlpha = centerData.b;

  vec2 bestOff = vec2(0.0);
  float bestDistSq = 1e9;
  bool found = false;

  for (int dy = -1; dy <= 1; dy++) {
    for (int dx = -1; dx <= 1; dx++) {
      vec2 np = p + vec2(float(dx), float(dy)) * uStep;
      if (np.x >= 0.0 && np.y >= 0.0 && np.x < safeSize.x && np.y < safeSize.y) {
        vec4 nd = texture(uJfa, (np + 0.5) / safeSize);
        if (nd.r > 0.0019) {
          vec2 cand = (np - p) + vec2(decOff(nd.r), decOff(nd.g));
          if (abs(cand.x) <= 63.0 && abs(cand.y) <= 63.0) {
            float d2 = dot(cand, cand);
            if (d2 < bestDistSq) {
              bestDistSq = d2;
              bestOff = cand;
              found = true;
            }
          }
        }
      }
    }
  }

  vec4 result = vec4(0.0, 0.0, origAlpha, 1.0);
  if (found) {
    result = vec4(encOff(bestOff.x), encOff(bestOff.y), origAlpha, 1.0);
  }

  fragColor = result;
}
