#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

// Initializes an 8-bit RGBA relative-offset Signed JFA seed buffer from an anti-aliased glyph mask.
// Channel layout (A is ALWAYS 1.0 to avoid premultiplied-alpha corruption in CanvasKit/Impeller):
//   R, G: relative offset (dx, dy) in texels mapped from [-63.0, +63.0] to [1..253]/255 (0.0 = no seed)
//   B:    original anti-aliased glyph alpha coverage (preserved across all JFA passes)
//   A:    1.0
// Uniforms: 0,1: uSize (texel dimensions) | sampler 0: uMask
uniform vec2 uSize;
uniform sampler2D uMask;

out vec4 fragColor;

float encOff(float d) {
  return clamp(floor(d * 2.0 + 127.5) / 255.0, 1.0 / 255.0, 253.0 / 255.0);
}

float sampleMask(vec2 p, vec2 safeSize) {
  vec2 cp = clamp(p, vec2(0.0), safeSize - vec2(1.0));
  return texture(uMask, (cp + 0.5) / safeSize).a;
}

void main() {
  vec2 safeSize = max(uSize, vec2(1.0));
  vec2 p = floor(FlutterFragCoord().xy);

  float aC = sampleMask(p, safeSize);
  float aL = sampleMask(p + vec2(-1.0, 0.0), safeSize);
  float aR = sampleMask(p + vec2(1.0, 0.0), safeSize);
  float aU = sampleMask(p + vec2(0.0, -1.0), safeSize);
  float aD = sampleMask(p + vec2(0.0, 1.0), safeSize);

  float inC = step(0.5, aC);
  float crosses = abs(inC - step(0.5, aL)) +
                  abs(inC - step(0.5, aR)) +
                  abs(inC - step(0.5, aU)) +
                  abs(inC - step(0.5, aD));
  bool isEdge = (aC > 0.004 && aC < 0.996) || (crosses > 0.5);

  vec4 result = vec4(0.0, 0.0, aC, 1.0);
  if (isEdge) {
    vec2 grad = vec2(aR - aL, aD - aU);
    float gLen = length(grad);
    vec2 seedOff = vec2(0.0);
    if (gLen > 0.001) {
      vec2 dir = grad / gLen;
      float shift = clamp((0.5 - aC) / max(gLen * 0.5, 0.5), -0.5, 0.5);
      seedOff = dir * shift;
    }
    result = vec4(encOff(seedOff.x), encOff(seedOff.y), aC, 1.0);
  }

  fragColor = result;
}
