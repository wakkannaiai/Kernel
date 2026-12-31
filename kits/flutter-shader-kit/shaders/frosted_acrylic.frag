#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

// 0,1: uSize | 2: uBlurRadius | 3: uFrostGrain | 4: uDark | 5: uCornerRadius | 6..8: uTintRgb
uniform vec2 uSize;
uniform float uBlurRadius;
uniform float uFrostGrain;
uniform float uDark;
uniform float uCornerRadius;
uniform vec3 uTintRgb;
uniform sampler2D uTexture;

out vec4 fragColor;

float sdRoundedBox(vec2 p, vec2 b, float r) {
  vec2 q = abs(p) - b + vec2(r);
  return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r;
}

float ign(vec2 pixel) {
  return fract(52.9829189 * fract(dot(pixel, vec2(0.06711056, 0.00583715))));
}

vec2 clampUv(vec2 uv) {
  return clamp(uv, vec2(0.001), vec2(0.999));
}

void main() {
  vec2 pos = FlutterFragCoord().xy;
  vec2 safeSize = max(uSize, vec2(1.0));
  vec2 uv = pos / safeSize;

  float r = max(min(uCornerRadius, min(safeSize.x, safeSize.y) * 0.5 - 1.0), 0.0);
  float d = sdRoundedBox(pos - safeSize * 0.5, safeSize * 0.5 - vec2(0.5), r);
  float alpha = 1.0 - smoothstep(-0.5, 0.75, d);

  vec4 result = vec4(0.0);
  if (alpha > 0.001) {
    vec2 px = vec2(max(uBlurRadius, 0.5)) / safeSize;
    vec4 acc = texture(uTexture, clampUv(uv)) * 0.18;

    float w1 = 0.09;
    float w2 = 0.04666;
    acc += texture(uTexture, clampUv(uv + px * vec2(0.52, 0.0))) * w1;
    acc += texture(uTexture, clampUv(uv + px * vec2(0.26, 0.45))) * w1;
    acc += texture(uTexture, clampUv(uv + px * vec2(-0.26, 0.45))) * w1;
    acc += texture(uTexture, clampUv(uv + px * vec2(-0.52, 0.0))) * w1;
    acc += texture(uTexture, clampUv(uv + px * vec2(-0.26, -0.45))) * w1;
    acc += texture(uTexture, clampUv(uv + px * vec2(0.26, -0.45))) * w1;

    acc += texture(uTexture, clampUv(uv + px * vec2(0.866, 0.5))) * w2;
    acc += texture(uTexture, clampUv(uv + px * vec2(0.0, 1.0))) * w2;
    acc += texture(uTexture, clampUv(uv + px * vec2(-0.866, 0.5))) * w2;
    acc += texture(uTexture, clampUv(uv + px * vec2(-0.866, -0.5))) * w2;
    acc += texture(uTexture, clampUv(uv + px * vec2(0.0, -1.0))) * w2;
    acc += texture(uTexture, clampUv(uv + px * vec2(0.866, -0.5))) * w2;

    float isDark = step(0.5, uDark);
    vec3 col = mix(acc.rgb, uTintRgb, mix(0.28, 0.34, isDark));
    col += (ign(pos) - 0.5) * clamp(uFrostGrain, 0.0, 0.12);

    float rim = 1.0 - smoothstep(0.0, 1.6, abs(d));
    float topBias = smoothstep(0.75, 0.0, uv.y);
    col += vec3(1.0) * rim * mix(0.52, 0.34, isDark) * (0.35 + 0.65 * topBias);
    col = clamp(col, 0.0, 1.0);
    result = vec4(col * alpha, alpha);
  }

  fragColor = result;
}
