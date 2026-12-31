#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

// 0,1: uSize | 2,3: uPointer (local px) | 4,5,6: uBaseColor (RGB 0..1)
// 7: uScale (0.5..2.0) | 8: uStrength (Delta-L budget 0..0.24)
// 9: uPatternId (0=Watercolor Wet-Edge, 1=Stained Glass Lead, 2=Lace Eyelet, 3=Oil Impasto Canvas)
// 10: uAmbientMode (0=Pure,1=Mica,2=Aurora,3=Vignette) | 11: uTime (seconds)
uniform vec2 uSize;
uniform vec2 uPointer;
uniform vec3 uBaseColor;
uniform float uScale;
uniform float uStrength;
uniform float uPatternId;
uniform float uAmbientMode;
uniform float uTime;

out vec4 fragColor;

float hash12(vec2 p) {
  vec3 p3 = fract(vec3(p.xyx) * 0.1031);
  p3 += dot(p3, p3.yzx + 33.33);
  return fract((p3.x + p3.y) * p3.z);
}

float ign(vec2 p) {
  return fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715))));
}

float valueNoise(vec2 p) {
  vec2 i = floor(p);
  vec2 f = fract(p);
  vec2 u = f * f * (3.0 - 2.0 * f);
  return mix(
    mix(hash12(i), hash12(i + vec2(1.0, 0.0)), u.x),
    mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), u.x),
    u.y
  );
}

float fbm(vec2 p) {
  float v = 0.0;
  float amp = 0.5;
  for (int i = 0; i < 4; i++) {
    v += valueNoise(p) * amp;
    p = p * 2.02 + vec2(13.7, 27.3);
    amp *= 0.5;
  }
  return v;
}

vec3 applyAmbientWash(vec3 baseCol, vec2 uv, vec2 pos, float ambientMode, float isDark) {
  float dA = length((uv - vec2(0.18, 0.16)) * vec2(1.15, 1.0));
  float dB = length((uv - vec2(0.84, 0.80)) * vec2(1.0, 1.2));
  vec3 micaTintA = mix(vec3(0.032, 0.044, 0.055), vec3(0.045, 0.062, 0.088), isDark);
  vec3 micaTintB = mix(vec3(-0.024, -0.018, -0.008), vec3(0.038, 0.028, 0.058), isDark);
  vec3 micaCol = baseCol + micaTintA * exp(-dA * dA * 2.6) + micaTintB * exp(-dB * dB * 2.8);

  float a1 = exp(-pow(length((uv - vec2(0.22, 0.24)) * vec2(1.1, 1.3)) * 1.45, 2.0));
  float a2 = exp(-pow(length((uv - vec2(0.76, 0.30)) * vec2(1.2, 1.1)) * 1.55, 2.0));
  float a3 = exp(-pow(length((uv - vec2(0.50, 0.85)) * vec2(0.9, 1.5)) * 1.45, 2.0));
  vec3 auroraShift = mix(
    vec3(-0.025, 0.012, 0.045) * a1 + vec3(0.032, -0.012, 0.042) * a2 + vec3(-0.018, 0.028, 0.022) * a3,
    vec3(-0.008, 0.042, 0.082) * a1 + vec3(0.052, 0.018, 0.086) * a2 + vec3(0.004, 0.052, 0.046) * a3,
    isDark
  );
  vec3 auroraCol = baseCol + auroraShift;

  float vigR = length((uv - vec2(0.5)) * vec2(1.22, 1.1));
  float vig = smoothstep(0.25, 0.98, vigR);
  vec3 vigCol = baseCol - vec3(mix(0.04, 0.068, isDark) * vig);

  float dither = (ign(pos) - 0.5) * 0.006;
  vec3 washed = baseCol;
  washed = mix(washed, micaCol + dither, step(0.5, ambientMode));
  washed = mix(washed, auroraCol + dither, step(1.5, ambientMode));
  washed = mix(washed, vigCol + dither, step(2.5, ambientMode));
  return clamp(washed, baseCol - vec3(0.075), baseCol + vec3(0.075));
}

void main() {
  vec2 pos = FlutterFragCoord().xy;
  vec2 safeSize = max(uSize, vec2(1.0));
  vec2 uv = pos / safeSize;
  float sc = clamp(uScale, 0.5, 2.0);
  float strength = clamp(uStrength, 0.0, 0.24);
  float luma = dot(uBaseColor, vec3(0.2126, 0.7152, 0.0722));
  float isDark = 1.0 - step(0.35, luma);

  vec3 canvasCol = applyAmbientWash(uBaseColor, uv, pos, uAmbientMode, isDark);
  vec2 ptrSafe = clamp(uPointer, vec2(-safeSize.x), safeSize * 2.0);
  float ptrProx = exp(-dot(pos - ptrSafe, pos - ptrSafe) / (260.0 * 260.0));

  // Pattern 0: Watercolor Wet-Edge Bleeding over cotton tooth
  float wcField = fbm(pos / (120.0 * sc));
  float wetEdge = exp(-pow((wcField - 0.52) * 18.0, 2.0)) * 0.65;
  float washBody = smoothstep(0.34, 0.66, wcField) * 0.38;
  float cotton = (ign(pos) - 0.5) * 0.24 + (valueNoise(pos / (3.5 * sc)) - 0.5) * 0.22;
  float p0 = -(washBody + wetEdge) * mix(1.0, -0.85, isDark) + cotton;

  // Pattern 1: Voronoi Stained Glass + Lead Cames (Mahoyo / Cathedral)
  float sgSize = 44.0 * sc;
  vec2 sgCell = floor(pos / sgSize);
  vec2 sgLoc = fract(pos / sgSize);
  float d1 = 8.0;
  float d2 = 8.0;
  float bestId = 0.0;
  for (int y = -1; y <= 1; y++) {
    for (int x = -1; x <= 1; x++) {
      vec2 o = vec2(float(x), float(y));
      vec2 rnd = vec2(hash12(sgCell + o + vec2(2.3, 9.1)), hash12(sgCell + o + vec2(15.2, 4.7)));
      float d = length(o + 0.16 + rnd * 0.68 - sgLoc);
      if (d < d1) {
        d2 = d1;
        d1 = d;
        bestId = rnd.x;
      } else if (d < d2) {
        d2 = d;
      }
    }
  }
  float lead = 1.0 - smoothstep(0.025, 0.068, d2 - d1);
  float paneLight = (bestId - 0.5) * 0.62 + ptrProx * 0.45;
  float p1 = mix(paneLight, -0.95, lead);

  // Pattern 2: Scalloped Eyelet Lace & Stitched Fabric (Yuzusoft / Classic Galgame)
  float lcStep = 28.0 * sc;
  vec2 lc = fract(pos / lcStep) - 0.5;
  float eyelet = 1.0 - smoothstep(0.11, 0.19, length(lc));
  float ring = 1.0 - smoothstep(0.02, 0.06, abs(length(lc) - 0.27));
  float petal = 1.0 - smoothstep(0.02, 0.065, abs(length(lc) - (0.38 + 0.05 * cos(atan(lc.y, lc.x) * 8.0))));
  float linen = (sin(pos.x * 1.4) + sin(pos.y * 1.4)) * 0.08;
  float p2 = (ring * 0.52 + petal * 0.42 - eyelet * 0.35 + linen) * mix(1.0, 0.85, isDark);

  // Pattern 3: Oil Impasto Linen Canvas & Dry-Brush Ridges
  vec2 pRot = mat2(0.82, -0.57, 0.57, 0.82) * pos;
  float warp = sin(pos.x * 1.05 / sc) * 0.5 + 0.5;
  float weft = sin(pos.y * 1.05 / sc) * 0.5 + 0.5;
  float brush = valueNoise(vec2(pRot.x * 0.04 / sc, pRot.y * 0.38 / sc));
  float p3 = ((warp * weft - 0.25) * 0.65 + (brush - 0.5) * 0.92) * (0.72 + 0.52 * ptrProx);

  float delta = p0;
  delta = mix(delta, p1, step(0.5, uPatternId));
  delta = mix(delta, p2, step(1.5, uPatternId));
  delta = mix(delta, p3, step(2.5, uPatternId));

  vec3 col = clamp(canvasCol + vec3(delta * strength), 0.0, 1.0);

  // Subtle pastel tint bloom for watercolor & jewel pane tint for stained glass
  float isWc = 1.0 - step(0.5, uPatternId);
  float isSg = step(0.5, uPatternId) * (1.0 - step(1.5, uPatternId));
  vec3 wcTint = mix(vec3(0.06, -0.02, 0.08), vec3(-0.04, 0.04, 0.09), smoothstep(0.3, 0.7, uv.x));
  vec3 sgTint = 0.5 + 0.5 * cos(6.28318 * (bestId + vec3(0.0, 0.33, 0.67)));
  col = mix(col, clamp(col + wcTint * (washBody + wetEdge) * strength * 2.2, 0.0, 1.0), isWc);
  col = mix(col, clamp(mix(col, sgTint, (1.0 - lead) * strength * 1.45), 0.0, 1.0), isSg);

  fragColor = vec4(col, 1.0);
}
