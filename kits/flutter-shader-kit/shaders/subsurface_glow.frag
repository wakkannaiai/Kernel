#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

// 0,1: uSize | 2,3: uPointer | 4: uPressed | 5: uDark | 6: uCornerRadius | 7..9: uTint
// 10: uHover | 11: uDisabled
uniform vec2 uSize;
uniform vec2 uPointer;
uniform float uPressed;
uniform float uDark;
uniform float uCornerRadius;
uniform vec3 uTint;
uniform float uHover;
uniform float uDisabled;

out vec4 fragColor;

float sdRoundedBox(vec2 p, vec2 b, float r) {
  vec2 q = abs(p) - b + vec2(r);
  return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r;
}

void main() {
  vec2 pos = FlutterFragCoord().xy;
  vec2 safeSize = max(uSize, vec2(1.0));
  vec2 uv = pos / safeSize;

  float r = min(uCornerRadius, min(safeSize.x, safeSize.y) * 0.5 - 1.0);
  float d = sdRoundedBox(pos - safeSize * 0.5, safeSize * 0.5 - vec2(0.5), max(r, 0.0));
  float alpha = 1.0 - smoothstep(-0.5, 0.75, d);
  if (alpha <= 0.001) {
    fragColor = vec4(0.0);
    return;
  }

  // Simulated translucent volume scattering (Subsurface Scattering)
  float coreDist = length((pos - uPointer) * vec2(0.75, 1.15));
  float sssRadius = max(safeSize.x * 0.48, 52.0);
  float sss = exp(-pow(coreDist / sssRadius, 1.35));

  // Inner edge thickness glow (thinner near bevels lets more light pass through)
  float edgeThickness = 1.0 - smoothstep(0.0, 14.0, max(-d, 0.0));
  float backLight = smoothstep(1.0, 0.0, uv.y) * 0.35 + edgeThickness * 0.55;

  float hover = clamp(uHover, 0.0, 1.0);
  float disabled = clamp(uDisabled, 0.0, 1.0);
  float pressBoost = 1.0 + hover * 0.18 + clamp(uPressed, 0.0, 1.0) * 0.35;
  float isDark = step(0.5, uDark);

  // Jewel-toned translucent base ensuring crisp white foreground readability in both themes
  vec3 deepBase = mix(uTint * 0.76, uTint * 0.44 + vec3(0.03, 0.06, 0.10), isDark);
  vec3 scatterCore = mix(uTint, mix(vec3(0.95, 0.99, 1.0), uTint * 1.15 + vec3(0.18), isDark), mix(0.28, 0.36, isDark));
  vec3 col = deepBase;
  col = mix(col, scatterCore, clamp((sss * 0.62 + backLight * 0.24) * pressBoost * (1.0 - disabled * 0.6), 0.0, 0.86));

  // Smooth specular jade crest along top edge
  float topLip = (1.0 - smoothstep(0.0, 1.8, abs(d))) * smoothstep(0.72, 0.0, uv.y);
  col += vec3(1.0) * topLip * mix(0.52, 0.42, isDark) * (1.0 - disabled * 0.6);

  // Crisp outer edge definition
  float rim = 1.0 - smoothstep(0.0, 1.2, abs(d));
  col += scatterCore * rim * 0.24 * pressBoost * (1.0 - disabled * 0.6);
  float luma = dot(col, vec3(0.299, 0.587, 0.114));
  col = mix(col, vec3(luma) * mix(0.85, 0.45, isDark), disabled * 0.65);
  col = clamp(col, 0.0, 1.0);

  fragColor = vec4(col * alpha, alpha);
}
