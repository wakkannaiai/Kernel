#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

// 0,1: uSize | 2: uTime | 3: uProgress (0..1) | 4: uRarity (0=R, 1=SR, 2=SSR)
// 5,6: uFocus (normalized 0..1) | 7,8,9: uPrimaryRgb
uniform vec2 uSize;
uniform float uTime;
uniform float uProgress;
uniform float uRarity;
uniform vec2 uFocus;
uniform vec3 uPrimaryRgb;

out vec4 fragColor;

float hash12(vec2 p) {
  vec3 p3 = fract(vec3(p.xyx) * 0.1031);
  p3 += dot(p3, p3.yzx + 33.33);
  return fract((p3.x + p3.y) * p3.z);
}

void main() {
  vec2 pos = FlutterFragCoord().xy;
  vec2 safeSize = max(uSize, vec2(1.0));
  vec2 uv = pos / safeSize;

  float aspect = safeSize.x / safeSize.y;
  vec2 p = vec2((uv.x - uFocus.x) * aspect, uv.y - uFocus.y);
  float dist = length(p);
  float angle = atan(p.y, p.x);

  float prog = clamp(uProgress, 0.0, 1.0);
  float isSsr = step(1.5, uRarity);
  float isSr = step(0.5, uRarity) * (1.0 - isSsr);

  // Rainbow prismatic shimmer reserved for SSR tier
  vec3 rainbow = 0.5 + 0.5 * cos(6.28318 * (angle * 0.32 + dist * 0.7 - uTime * 0.35 + vec3(0.0, 0.33, 0.67)));
  vec3 rarityCol = mix(uPrimaryRgb, mix(uPrimaryRgb, rainbow, 0.42), isSsr);

  // Dark cosmic backdrop dimming
  vec3 col = mix(vec3(0.03, 0.045, 0.08), vec3(0.045, 0.032, 0.068), isSr + isSsr * 0.5);
  col += rarityCol * exp(-dist * dist * 3.8) * (0.28 + 0.24 * isSsr);

  // Phase 1 (0..0.38): Descending meteor / terminal summoning beam
  float p1 = clamp(prog / 0.38, 0.0, 1.0);
  float beamFade = 1.0 - smoothstep(0.32, 0.58, prog);
  float beamHeadY = mix(-0.18, uFocus.y, p1);
  float beamTrail = smoothstep(beamHeadY + 0.08, beamHeadY - 0.55, uv.y) * step(uv.y, beamHeadY + 0.06);
  float beamCore = exp(-pow(p.x * (24.0 - 8.0 * isSsr), 2.0)) * beamTrail * beamFade;
  float cometHead = exp(-pow(length(vec2(p.x, uv.y - beamHeadY)) * 11.0, 2.0)) * beamFade;
  col += mix(rarityCol, vec3(1.0), 0.72) * (beamCore * 1.1 + cometHead * 1.5);

  // Phase 2 (0.34..0.70): Nova flash burst + expanding shockwave ring
  float p2 = clamp((prog - 0.34) / 0.36, 0.0, 1.0);
  float burstEnv = sin(p2 * 3.14159265) * step(0.34, prog) * (1.0 - step(0.70, prog));
  float ringR = mix(0.04, 1.25, p2);
  float ring = exp(-pow((dist - ringR) * 14.0, 2.0)) * (1.0 - p2) * step(0.34, prog);
  col += mix(rarityCol, vec3(1.0, 0.96, 0.88), 0.78) * burstEnv * exp(-dist * 3.2) * (0.95 + 0.55 * isSsr);
  col += mix(rarityCol, vec3(1.0), 0.55) * ring * (0.75 + 0.45 * isSsr);

  // Phase 3 (0.42..1.0): Rotating volumetric god rays & drifting star dust
  float p3 = smoothstep(0.42, 0.66, prog);
  float rayCount = mix(6.0, 10.0, isSsr);
  float rayA = pow(max(0.0, 0.5 + 0.5 * sin(angle * rayCount + uTime * 0.65)), 4.0);
  float rayB = pow(max(0.0, 0.5 + 0.5 * cos(angle * (rayCount - 2.0) - uTime * 0.42)), 5.0);
  float godRays = (rayA * 0.65 + rayB * 0.45) * exp(-dist * 1.95) * p3;
  col += rarityCol * godRays * (0.48 + 0.38 * isSr + 0.68 * isSsr);

  // Procedural star sparkles
  vec2 cell = floor(uv * 22.0);
  vec2 f = fract(uv * 22.0) - 0.5;
  float h = hash12(cell);
  float twinkle = 0.5 + 0.5 * sin(uTime * (2.5 + h * 4.0) + h * 24.0);
  float sparkMask = step(mix(0.92, 0.84, isSsr), h) * (1.0 - smoothstep(0.0, 0.16, length(f)));
  col += mix(vec3(1.0), rarityCol, 0.45) * sparkMask * twinkle * p3 * (0.65 + 0.6 * isSsr);

  float vig = smoothstep(0.35, 1.15, dist);
  col *= 1.0 - vig * 0.42;

  col = clamp(col, 0.0, 1.0);
  fragColor = vec4(max(col, vec3(0.0)), 1.0);
}
