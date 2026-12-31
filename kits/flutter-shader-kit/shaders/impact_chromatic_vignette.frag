#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

// 0,1: uSize | 2: uImpact | 3: uLowHealth | 4: uTime | 5,6,7: uTintRgb
uniform vec2 uSize;
uniform float uImpact;
uniform float uLowHealth;
uniform float uTime;
uniform vec3 uTintRgb;
uniform sampler2D uTexture;

out vec4 fragColor;

vec2 clampUv(vec2 uv) {
  return clamp(uv, vec2(0.001), vec2(0.999));
}

void main() {
  vec2 pos = FlutterFragCoord().xy;
  vec2 safeSize = max(uSize, vec2(1.0));
  vec2 uv = pos / safeSize;

  float impact = clamp(uImpact, 0.0, 1.0);
  float lowHp = clamp(uLowHealth, 0.0, 1.0);

  vec2 delta = uv - vec2(0.5);
  float dist = length(delta * vec2(1.05, 1.0));

  // Radial RGB chromatic aberration driven by hit impact
  float caAmt = impact * 0.016 * (0.25 + dist * 1.45);
  vec2 dir = dist > 0.0001 ? delta / dist : vec2(0.0);
  vec4 base = texture(uTexture, clampUv(uv));
  float r = texture(uTexture, clampUv(uv + dir * caAmt)).r;
  float g = base.g;
  float b = texture(uTexture, clampUv(uv - dir * caAmt)).b;
  vec3 col = vec3(r, g, b);

  // Subtle corner impact flash streaks at hit peak
  float angle = atan(delta.y, delta.x);
  float rays = pow(abs(sin(angle * 9.0 + floor(uTime * 16.0) * 1.7)), 6.0);
  float streakMask = smoothstep(0.36, 0.85, dist) * rays * impact * 0.22;

  // Breathing edge vignette for impact & low-HP danger warning
  float pulse = 0.65 + 0.35 * sin(uTime * 6.5);
  float vigWeight = max(impact * 0.52, lowHp * 0.38 * pulse);
  float edgeMask = smoothstep(0.28, 0.88, dist) * vigWeight;

  col = mix(col, uTintRgb, clamp(edgeMask + streakMask, 0.0, 0.72));
  col = clamp(col, 0.0, 1.0);

  fragColor = vec4(max(col, vec3(0.0)) * base.a, base.a);
}
