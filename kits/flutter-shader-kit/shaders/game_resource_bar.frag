#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

// 0,1: uSize | 2: uValue | 3: uTrailValue | 4: uShieldValue | 5: uSegments
// 6: uWaveAmp | 7: uSkew | 8: uTime | 9,10,11: uFillRgb | 12,13,14: uTrailRgb | 15: uLowPulse
uniform vec2 uSize;
uniform float uValue;
uniform float uTrailValue;
uniform float uShieldValue;
uniform float uSegments;
uniform float uWaveAmp;
uniform float uSkew;
uniform float uTime;
uniform vec3 uFillRgb;
uniform vec3 uTrailRgb;
uniform float uLowPulse;

out vec4 fragColor;

float sdBox(vec2 p, vec2 b) {
  vec2 d = abs(p) - b;
  return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}

void main() {
  vec2 pos = FlutterFragCoord().xy;
  vec2 safeSize = max(uSize, vec2(1.0));
  vec2 uv = pos / safeSize;

  float skewOffset = (uv.y - 0.5) * uSkew * safeSize.y;
  vec2 pSkew = vec2(pos.x + skewOffset, pos.y);
  float skewPad = abs(uSkew) * safeSize.y * 0.5 + 1.0;
  vec2 halfBox = vec2(max(safeSize.x * 0.5 - skewPad, 2.0), max(safeSize.y * 0.5 - 1.0, 2.0));
  vec2 localP = pSkew - safeSize * 0.5;
  float outerD = sdBox(localP, halfBox);
  float alpha = 1.0 - smoothstep(-0.5, 0.8, outerD);
  if (alpha <= 0.001) {
    fragColor = vec4(0.0);
    return;
  }

  float innerW = max(halfBox.x * 2.0, 1.0);
  float barU = clamp((localP.x + halfBox.x) / innerW, 0.0, 1.0);

  // Dark recessed track trough
  vec3 trough = mix(vec3(0.055, 0.068, 0.095), vec3(0.09, 0.11, 0.15), 1.0 - uv.y);
  float hatch = step(0.5, fract((pSkew.x + pSkew.y) * 0.09)) * 0.025;
  vec3 col = trough + vec3(hatch);

  float v = clamp(uValue, 0.0, 1.0);
  float trail = max(v, clamp(uTrailValue, 0.0, 1.0));
  float shield = clamp(uShieldValue, 0.0, 1.0);

  // Animated liquid / plasma meniscus edge
  float wave = sin(uv.y * 12.0 + uTime * 4.2) * 0.011 + cos(uv.y * 23.0 - uTime * 2.9) * 0.005;
  float meniscus = wave * clamp(uWaveAmp, 0.0, 2.0) * step(0.005, v) * step(v, 0.995);
  float effV = clamp(v + meniscus, 0.0, 1.0);

  float aa = max(1.2 / innerW, 0.002);
  float trailMask = 1.0 - smoothstep(trail - aa, trail + aa, barU);
  float fillMask = 1.0 - smoothstep(effV - aa, effV + aa, barU);

  // Lagging damage ghost bar
  float ghostZone = clamp(trailMask - fillMask, 0.0, 1.0);
  vec3 ghostCol = mix(uTrailRgb * 0.85, uTrailRgb * 1.15, 1.0 - uv.y);
  col = mix(col, ghostCol, ghostZone * 0.95);

  // Main fill with specular sweep and meniscus edge glow
  float sheenPos = fract(uTime * 0.24);
  float sheen = exp(-pow((barU - sheenPos) * 5.2, 2.0)) * 0.22;
  float vGrad = mix(0.76, 1.14, 1.0 - uv.y);
  vec3 bodyCol = uFillRgb * vGrad + vec3(sheen);
  float edgeGlow = exp(-pow((barU - effV) * max(innerW * 0.085, 8.0), 2.0)) * step(0.005, v) * step(v, 0.995);
  bodyCol += mix(uFillRgb, vec3(1.0), 0.72) * edgeGlow * (0.48 + 0.28 * uWaveAmp);

  float pulse = 0.5 + 0.5 * sin(uTime * 7.5);
  bodyCol = mix(bodyCol, vec3(1.0, 0.24, 0.30), clamp(uLowPulse, 0.0, 1.0) * pulse * 0.42);
  col = mix(col, bodyCol, fillMask);

  // Translucent shield overlay bar along top half / outer edge
  if (shield > 0.001) {
    float shMask = 1.0 - smoothstep(shield - aa, shield + aa, barU);
    float shBand = smoothstep(0.0, 0.22, uv.y) * (1.0 - smoothstep(0.68, 1.0, uv.y));
    float shLine = 1.0 - smoothstep(0.0, 0.09, abs(barU - shield));
    vec3 shRgb = vec3(0.64, 0.92, 1.0);
    col = mix(col, shRgb, shMask * (0.28 + 0.22 * shBand));
    col += shRgb * shLine * 0.42 * step(shield, 0.995);
  }

  // Fixed-pixel non-stretching segment divider notches
  float segCount = floor(uSegments);
  if (segCount >= 2.0) {
    float segF = fract(barU * segCount);
    float segDistPx = min(segF, 1.0 - segF) * (innerW / segCount);
    float innerMask = step(0.015, barU) * step(barU, 0.985);
    float majorLine = 1.0 - smoothstep(0.35, 1.15, segDistPx);
    col = mix(col, vec3(0.02, 0.03, 0.05), majorLine * innerMask * 0.58);
  }

  // Top bevel glass highlight and crisp border
  float topGlass = (1.0 - smoothstep(0.08, 0.42, uv.y)) * 0.14;
  col += vec3(topGlass);
  float rim = 1.0 - smoothstep(0.0, 1.35, abs(outerD));
  vec3 rimCol = mix(vec3(0.55, 0.65, 0.78), uFillRgb, 0.35 + 0.35 * clamp(uLowPulse, 0.0, 1.0) * pulse);
  col = mix(col, rimCol, rim * 0.78);

  col = clamp(col, 0.0, 1.0);
  fragColor = vec4(max(col, vec3(0.0)) * alpha, alpha);
}
