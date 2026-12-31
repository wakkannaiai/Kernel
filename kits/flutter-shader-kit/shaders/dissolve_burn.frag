#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

// 0,1: uSize | 2: uProgress (0..1) | 3: uEdgeWidth | 4..6: uBurnColor
uniform vec2 uSize;
uniform float uProgress;
uniform float uEdgeWidth;
uniform vec3 uBurnColor;
uniform sampler2D uTexture;

out vec4 fragColor;

float hash21(vec2 p) {
  p = fract(p * vec2(127.1, 311.7));
  p += dot(p, p + 45.32);
  return fract(p.x * p.y);
}

float vnoise(vec2 p) {
  vec2 i = floor(p);
  vec2 f = fract(p);
  vec2 u = f * f * (3.0 - 2.0 * f);
  return mix(
    mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
    mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x),
    u.y
  );
}

float fbm2(vec2 p) {
  return 0.62 * vnoise(p) + 0.38 * vnoise(p * 2.15 + vec2(4.7, 8.3));
}

void main() {
  vec2 pos = FlutterFragCoord().xy;
  vec2 safeSize = max(uSize, vec2(1.0));
  vec2 uv = clamp(pos / safeSize, vec2(0.001), vec2(0.999));

  vec4 tex = texture(uTexture, uv);
  vec4 result = tex;

  if (uProgress > 0.001) {
    float aspect = safeSize.x / safeSize.y;
    float n = fbm2(vec2(uv.x * aspect, uv.y) * 5.2);
    float field = clamp(n * 0.72 + uv.x * 0.28, 0.0, 1.0);
    float threshold = uProgress * 1.12;

    if (field < threshold) {
      result = vec4(0.0);
    } else {
      float edgeW = max(uEdgeWidth, 0.02);
      float edgeDist = field - threshold;
      float edgeMask = 1.0 - smoothstep(0.0, edgeW, edgeDist);
      float hotCore = 1.0 - smoothstep(0.0, edgeW * 0.36, edgeDist);

      vec3 flame = mix(uBurnColor, vec3(1.0, 0.96, 0.78), hotCore * 0.85);
      float keepAlpha = tex.a;
      vec3 rawRgb = mix(tex.rgb, flame * keepAlpha, edgeMask * 0.96);
      float outA = max(keepAlpha, edgeMask * 0.65);
      result = vec4(clamp(rawRgb, 0.0, 1.0), clamp(outA, 0.0, 1.0));
    }
  }

  fragColor = result;
}
