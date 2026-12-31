#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

// 0,1: uSize | 2: uTime | 3: uCornerRadius | 4: uBorderWidth
// 5: uShapeMode (0 = rounded, 1 = 45-deg chamfered) | 6: uDualBeam | 7: uDark
// 8..10: uAccent | 11..13: uSecondary
uniform vec2 uSize;
uniform float uTime;
uniform float uCornerRadius;
uniform float uBorderWidth;
uniform float uShapeMode;
uniform float uDualBeam;
uniform float uDark;
uniform vec3 uAccent;
uniform vec3 uSecondary;

out vec4 fragColor;

float sdRoundedBox(vec2 p, vec2 b, float r) {
  vec2 q = abs(p) - b + vec2(r);
  return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r;
}

float sdChamferBox(vec2 p, vec2 b, float r) {
  vec2 a = abs(p);
  float dBox = max(a.x - b.x, a.y - b.y);
  float dCut = (a.x + a.y - (b.x + b.y - r)) * 0.70710678;
  return max(dBox, dCut);
}

float cometBeam(float s, float head) {
  float behind = fract(head - s);
  float ahead = 1.0 - behind;
  float trail = exp(-behind * 8.5) * smoothstep(0.55, 0.04, behind);
  float nose = exp(-ahead * 55.0);
  return clamp(max(trail, nose), 0.0, 1.0);
}

void main() {
  vec2 pos = FlutterFragCoord().xy;
  vec2 safeSize = max(uSize, vec2(1.0));
  vec2 centered = pos - safeSize * 0.5;

  float bw = max(uBorderWidth, 1.2);
  float hx = max(safeSize.x * 0.5 - bw - 0.6, 1.0);
  float hy = max(safeSize.y * 0.5 - bw - 0.6, 1.0);
  float r = clamp(uCornerRadius, 0.0, min(hx, hy) * 0.95);
  float sx = max(hx - r, 0.0);
  float sy = max(hy - r, 0.0);

  float isChamfer = step(0.5, uShapeMode);
  float dRound = sdRoundedBox(centered, vec2(hx, hy), r);
  float dChamfer = sdChamferBox(centered, vec2(hx, hy), r);
  float d = mix(dRound, dChamfer, isChamfer);

  // Exact clockwise arc-length parameterization around perimeter s in [0, 1).
  float cLen = mix(1.5707963 * r, 1.4142136 * r, isChamfer);
  float perimeter = max(4.0 * (sx + sy + cLen), 1.0);

  float ax = abs(centered.x);
  float ay = abs(centered.y);
  float dx = ax - sx;
  float dy = ay - sy;

  float tRound = (1.5707963 - atan(max(dy, 0.0), max(dx, 0.0))) / 1.5707963;
  float tChamfer = clamp(0.5 + (dx - dy) / max(2.0 * r, 0.001), 0.0, 1.0);
  float tCorner = mix(tRound, tChamfer, isChamfer);

  float arc = 0.0;
  if (dx > 0.0 && dy > 0.0) {
    if (centered.x >= 0.0 && centered.y < 0.0) {
      arc = 2.0 * sx + tCorner * cLen;
    } else if (centered.x >= 0.0 && centered.y >= 0.0) {
      arc = 2.0 * sx + cLen + 2.0 * sy + (1.0 - tCorner) * cLen;
    } else if (centered.x < 0.0 && centered.y >= 0.0) {
      arc = 4.0 * sx + 2.0 * cLen + 2.0 * sy + tCorner * cLen;
    } else {
      arc = 4.0 * sx + 3.0 * cLen + 4.0 * sy + (1.0 - tCorner) * cLen;
    }
  } else if ((hx - ax) < (hy - ay)) {
    if (centered.x >= 0.0) {
      arc = 2.0 * sx + cLen + clamp(centered.y + sy, 0.0, 2.0 * sy);
    } else {
      arc = 4.0 * sx + 3.0 * cLen + 2.0 * sy + clamp(sy - centered.y, 0.0, 2.0 * sy);
    }
  } else {
    if (centered.y < 0.0) {
      arc = clamp(centered.x + sx, 0.0, 2.0 * sx);
    } else {
      arc = 2.0 * sx + 2.0 * cLen + 2.0 * sy + clamp(sx - centered.x, 0.0, 2.0 * sx);
    }
  }

  float s = fract(arc / perimeter);
  float head1 = fract(uTime);
  float head2 = fract(head1 + 0.5);
  float beam1 = cometBeam(s, head1);
  float beam2 = cometBeam(s, head2) * step(0.5, uDualBeam);
  float beamTotal = clamp(beam1 + beam2 * 0.85, 0.0, 1.25);

  float stroke = 1.0 - smoothstep(bw * 0.5, bw * 0.5 + 1.15, abs(d));
  float outerHalo = exp(-max(d, 0.0) / 5.5) * smoothstep(-2.4, -0.2, d) * 0.45;
  float bandAlpha = clamp(stroke + outerHalo, 0.0, 1.0);

  float isDark = step(0.5, uDark);
  float ambientRing = stroke * mix(0.24, 0.20, isDark);
  vec3 baseRingColor = mix(mix(vec3(0.78), uAccent, 0.12), mix(vec3(0.36), uAccent, 0.12), isDark);
  float beamWeight = beam1 + beam2 * 0.85 + 0.0001;
  vec3 beamHue = (uAccent * beam1 + uSecondary * (beam2 * 0.85)) / beamWeight;
  vec3 hotColor = mix(beamHue, vec3(1.0), clamp(max(beam1, beam2) * mix(0.18, 0.55, isDark), 0.0, mix(0.24, 0.65, isDark)));

  float activeAlpha = bandAlpha * beamTotal * mix(0.96, 1.0, isDark);
  float alpha = clamp(ambientRing + activeAlpha, 0.0, 1.0);
  vec3 rawRgb = baseRingColor * ambientRing + hotColor * activeAlpha;
  vec3 col = alpha > 0.001 ? clamp(rawRgb / alpha, 0.0, 1.0) : vec3(0.0);

  fragColor = vec4(col * alpha, alpha);
}
