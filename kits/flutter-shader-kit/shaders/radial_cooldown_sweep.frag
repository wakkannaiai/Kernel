#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

// 0,1: uSize | 2: uProgress (0 ready..1 full CD) | 3: uTime | 4: uReadyFlash
// 5: uShapeMode (0 rounded rect, 1 circle, 2 chamfered octagon) | 6,7,8: uAccentRgb
uniform vec2 uSize;
uniform float uProgress;
uniform float uTime;
uniform float uReadyFlash;
uniform float uShapeMode;
uniform vec3 uAccentRgb;

out vec4 fragColor;

float sdRoundedBox(vec2 p, vec2 b, float r) {
  vec2 q = abs(p) - b + vec2(r);
  return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r;
}

float sdChamferBox(vec2 p, vec2 b, float c) {
  vec2 ap = abs(p);
  float boxD = max(ap.x - b.x, ap.y - b.y);
  float diagD = (ap.x + ap.y - (b.x + b.y - c)) * 0.70710678;
  return max(boxD, diagD);
}

void main() {
  vec2 pos = FlutterFragCoord().xy;
  vec2 safeSize = max(uSize, vec2(1.0));
  vec2 center = safeSize * 0.5;
  vec2 p = pos - center;
  vec2 halfB = max(center - vec2(1.0), vec2(2.0));
  float minDim = min(halfB.x, halfB.y);

  float d = sdRoundedBox(p, halfB, min(10.0, minDim * 0.35));
  float dCircle = length(p) - minDim;
  float dChamfer = sdChamferBox(p, halfB, minDim * 0.36);
  d = mix(d, dCircle, step(0.5, uShapeMode) * (1.0 - step(1.5, uShapeMode)));
  d = mix(d, dChamfer, step(1.5, uShapeMode));

  float mask = 1.0 - smoothstep(-0.5, 0.75, d);
  if (mask <= 0.001) {
    fragColor = vec4(0.0);
    return;
  }

  float cd = clamp(uProgress, 0.0, 1.0);
  // 12 o'clock clockwise angle normalized to [0, 1)
  float angle = atan(p.x, -p.y);
  float cw = fract(angle / 6.2831853 + 1.0);

  vec3 col = vec3(0.0);
  float alpha = 0.0;

  if (cd > 0.001) {
    float sweepMask = 1.0 - smoothstep(cd - 0.006, cd + 0.006, cw);
    col = vec3(0.03, 0.04, 0.065);
    alpha = sweepMask * 0.72;

    // Bright glowing leading sweep edge line
    float handDist = abs(cw - cd);
    handDist = min(handDist, 1.0 - handDist);
    float handLine = (1.0 - smoothstep(0.0, 0.022, handDist)) * step(cd, 0.992);
    vec3 handCol = mix(uAccentRgb, vec3(1.0), 0.55);
    col = mix(col, handCol, handLine);
    alpha = max(alpha, handLine * 0.92);

    // Outer progress ring glow tracking remaining cooldown
    float rimBand = 1.0 - smoothstep(0.0, 2.2, abs(d + 1.6));
    float rimFill = (1.0 - smoothstep(cd - 0.01, cd + 0.01, cw)) * rimBand;
    col = mix(col, uAccentRgb * 1.15, rimFill * 0.95);
    alpha = max(alpha, rimFill * 0.85);
  }

  // Additive ready-flash wave when cooldown completes
  float flash = clamp(uReadyFlash, 0.0, 1.0);
  if (flash > 0.001) {
    float rNorm = length(p) / max(minDim, 1.0);
    float wavePos = 1.25 * (1.0 - flash);
    float ring = exp(-pow((rNorm - wavePos) * 5.2, 2.0));
    float rimBurst = 1.0 - smoothstep(0.0, 4.5, abs(d + 1.2));
    float intensity = clamp((ring * 0.72 + rimBurst * 0.9 + 0.28) * flash, 0.0, 1.0);
    vec3 flashCol = mix(uAccentRgb, vec3(1.0, 0.98, 0.9), 0.65);
    col = mix(col, flashCol, clamp(intensity, 0.0, 1.0));
    alpha = max(alpha, intensity * 0.88);
  }

  // Subtle ready-state border shimmer
  if (cd <= 0.001 && flash <= 0.001) {
    float rim = 1.0 - smoothstep(0.0, 1.5, abs(d + 0.8));
    float glint = 0.25 + 0.25 * sin(angle * 2.0 - uTime * 2.2);
    col = mix(col, uAccentRgb, rim);
    alpha = max(alpha, rim * glint);
  }

  alpha *= mask;
  col = clamp(col, 0.0, 1.0);
  fragColor = vec4(max(col, vec3(0.0)) * alpha, alpha);
}
