#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

// 0,1: uSize | 2: uTime | 3: uCornerRadius | 4: uBorderWidth | 5: uDark | 6..8: uAccent
uniform vec2 uSize;
uniform float uTime;
uniform float uCornerRadius;
uniform float uBorderWidth;
uniform float uDark;
uniform vec3 uAccent;

out vec4 fragColor;

float sdRoundedBox(vec2 p, vec2 b, float r) {
  vec2 q = abs(p) - b + vec2(r);
  return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r;
}

void main() {
  vec2 pos = FlutterFragCoord().xy;
  vec2 safeSize = max(uSize, vec2(1.0));
  vec2 centered = pos - safeSize * 0.5;
  float bw = max(uBorderWidth, 1.2);
  float r = max(min(uCornerRadius, min(safeSize.x, safeSize.y) * 0.5 - bw), 0.0);

  float d = sdRoundedBox(centered, safeSize * 0.5 - vec2(bw + 0.6), r);
  float stroke = 1.0 - smoothstep(bw * 0.5, bw * 0.5 + 1.15, abs(d));

  // Keep glow strictly on the perimeter and outer halo (zero interior wedge over text)
  float outerHalo = exp(-max(d, 0.0) / 5.5) * smoothstep(-2.4, -0.2, d) * 0.45;
  float bandAlpha = clamp(stroke + outerHalo, 0.0, 1.0);

  // Smooth continuous polar beam without hard diagonal seam
  float angle = atan(centered.y, centered.x);
  float phase = angle - uTime * 2.05;
  float wave1 = pow(0.5 + 0.5 * cos(phase), 6.0);
  float wave2 = pow(0.5 + 0.5 * cos(phase + 3.1415926), 10.0) * 0.55;
  float beam = clamp(wave1 * 1.15 + wave2, 0.0, 1.25);

  float isDark = step(0.5, uDark);
  float ambientRing = stroke * mix(0.24, 0.20, isDark);
  vec3 hotColor = mix(uAccent, vec3(1.0), clamp(wave1 * mix(0.18, 0.65, isDark), 0.0, mix(0.24, 0.72, isDark)));
  vec3 baseRingColor = mix(mix(vec3(0.78), uAccent, 0.12), mix(vec3(0.36), uAccent, 0.12), isDark);

  float beamActive = bandAlpha * beam * mix(0.95, 1.0, isDark);
  float alpha = clamp(ambientRing + beamActive, 0.0, 1.0);
  vec3 rawRgb = baseRingColor * ambientRing + hotColor * beamActive;
  vec3 col = alpha > 0.001 ? clamp(rawRgb / alpha, 0.0, 1.0) : vec3(0.0);

  fragColor = vec4(col * alpha, alpha);
}
