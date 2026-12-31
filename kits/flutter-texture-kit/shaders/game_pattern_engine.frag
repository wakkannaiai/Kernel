#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

// 0,1: uSize | 2,3: uPointer (local px) | 4,5,6: uBaseColor (RGB 0..1)
// 7: uScale (0.5..2.0) | 8: uStrength (Delta-L budget 0..0.24)
// 9: uPatternId (0=Hex Armor, 1=Bayer Dither, 2=Aged Parchment, 3=Hammered Slate)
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
    p = p * 2.03 + vec2(17.1, 31.7);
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
  vec3 vigCol = baseCol - vec3(mix(0.048, 0.068, isDark) * vig);

  float dither = (ign(pos) - 0.5) * 0.006;
  vec3 washed = baseCol;
  washed = mix(washed, micaCol + dither, step(0.5, ambientMode));
  washed = mix(washed, auroraCol + dither, step(1.5, ambientMode));
  washed = mix(washed, vigCol + dither, step(2.5, ambientMode));
  return clamp(washed, baseCol - vec3(0.075), baseCol + vec3(0.075));
}

float hexDist(vec2 p) {
  p = abs(p);
  return max(dot(p, vec2(0.5, 0.8660254)), p.x);
}

float bayer4(vec2 p) {
  float x = mod(floor(p.x), 4.0);
  float y = mod(floor(p.y), 4.0);
  float m0 = step(0.5, mod(x + y, 2.0));
  float m1 = step(0.5, mod(y, 2.0));
  float m2 = step(0.5, mod(floor(x * 0.5) + floor(y * 0.5), 2.0));
  float m3 = step(0.5, mod(floor(y * 0.5), 2.0));
  return (m0 * 8.0 + m1 * 4.0 + m2 * 2.0 + m3) / 16.0;
}

void main() {
  vec2 pos = FlutterFragCoord().xy;
  vec2 safeSize = max(uSize, vec2(1.0));
  vec2 uv = pos / safeSize;
  float sc = clamp(uScale, 0.5, 2.0);
  float strength = clamp(uStrength, 0.0, 0.24);
  float luma = dot(uBaseColor, vec3(0.2126, 0.7152, 0.0722));
  float isDark = 1.0 - step(0.35, luma);
  float inkSign = mix(-1.0, 1.0, isDark);

  vec3 canvasCol = applyAmbientWash(uBaseColor, uv, pos, uAmbientMode, isDark);
  vec2 ptrSafe = clamp(uPointer, vec2(-safeSize.x), safeSize * 2.0);
  float ptrDist = length(pos - ptrSafe);
  float ptrProx = exp(-ptrDist * ptrDist / (240.0 * 240.0));

  // Pattern 0: Hexagonal Sci-Fi Armor Lattice (Arknights / Mech HUD)
  vec2 r = vec2(1.0, 1.7320508);
  vec2 hP = pos / (28.0 * sc);
  vec2 a = mod(hP, r) - r * 0.5;
  vec2 b = mod(hP - r * 0.5, r) - r * 0.5;
  vec2 gv = dot(a, a) < dot(b, b) ? a : b;
  vec2 cellId = floor(hP - gv);
  float hd = hexDist(gv);
  float groove = smoothstep(0.41, 0.49, hd);
  float bevel = (1.0 - smoothstep(0.28, 0.43, hd)) * 0.42;
  float plateHash = hash12(cellId) - 0.5;
  float microHatch = step(0.5, fract((gv.x - gv.y) * 9.0)) * step(0.35, hash12(cellId + vec2(5.1, 2.7))) * 0.14;
  float p0 = (groove * 0.85 * inkSign * -1.0) + (bevel + plateHash * 0.24 + microHatch) * (0.45 + 0.75 * ptrProx);

  // Pattern 1: 4x4 Ordered Bayer Pixel Dither (Balatro / ZZZ / Retro)
  float pxCell = 4.0 * sc;
  float bVal = bayer4(pos / pxCell);
  float field = 0.38 + 0.24 * sin(uv.x * 5.2 + uv.y * 2.4 + uTime * 0.18) + ptrProx * 0.26;
  float ditherBit = step(bVal, field);
  float scanBand = 0.5 + 0.5 * sin(pos.y * 1.15);
  float p1 = ((ditherBit - 0.45) * 0.82 + (scanBand - 0.5) * 0.28) * inkSign;

  // Pattern 2: Occult Aged Parchment (Reverse: 1999 / Grimoire)
  vec2 pUv = pos / (110.0 * sc);
  float blotch = fbm(pUv * 0.85);
  float fiberH = valueNoise(vec2(pos.x * 0.03 / sc, pos.y * 0.35 / sc));
  float fiberV = valueNoise(vec2(pos.x * 0.32 / sc, pos.y * 0.028 / sc));
  float foxing = step(0.86, hash12(floor(pos / (22.0 * sc)))) * (1.0 - smoothstep(0.1, 0.5, length(fract(pos / (22.0 * sc)) - 0.5)));
  float edgeBurn = smoothstep(0.38, 0.96, length((uv - 0.5) * vec2(1.18, 1.08)));
  float p2 = (blotch - 0.5) * 0.95 + (fiberH + fiberV - 1.0) * 0.28 - foxing * 0.36 - edgeBurn * 0.48;

  // Pattern 3: Dungeon Hammered Iron & Slate (Hollow Knight / ARPG)
  float cellSz = 26.0 * sc;
  vec2 vCell = floor(pos / cellSz);
  vec2 vLoc = fract(pos / cellSz);
  float d1 = 8.0;
  float d2 = 8.0;
  vec2 bestG = vec2(0.0);
  for (int y = -1; y <= 1; y++) {
    for (int x = -1; x <= 1; x++) {
      vec2 o = vec2(float(x), float(y));
      vec2 rnd = vec2(hash12(vCell + o + vec2(4.3, 1.9)), hash12(vCell + o + vec2(11.7, 8.2)));
      vec2 d = o + 0.15 + rnd * 0.70 - vLoc;
      float dist = length(d);
      if (dist < d1) {
        d2 = d1;
        d1 = dist;
        bestG = d;
      } else if (dist < d2) {
        d2 = dist;
      }
    }
  }
  float ridge = 1.0 - smoothstep(0.015, 0.09, d2 - d1);
  vec3 norm = normalize(vec3(bestG * 1.65, 0.85));
  vec3 lDir = normalize(vec3(clamp((ptrSafe - pos) / 280.0, vec2(-1.1), vec2(1.1)), 1.0));
  float diff = dot(norm, lDir);
  float grain = (ign(pos) - 0.5) * 0.22;
  float p3 = (diff - 0.58) * 0.85 - ridge * 0.55 + grain;

  float delta = p0;
  delta = mix(delta, p1, step(0.5, uPatternId));
  delta = mix(delta, p2, step(1.5, uPatternId));
  delta = mix(delta, p3, step(2.5, uPatternId));

  // Keep aged parchment warm-sepia when in parchment mode
  vec3 col = clamp(canvasCol + vec3(delta * strength), 0.0, 1.0);
  float isParchment = step(1.5, uPatternId) * (1.0 - step(2.5, uPatternId));
  vec3 sepiaTint = mix(vec3(0.11, 0.06, -0.05), vec3(-0.08, -0.03, 0.04), step(0.0, delta));
  col = mix(col, clamp(canvasCol + vec3(delta * strength) + sepiaTint * abs(delta) * strength * 1.6, 0.0, 1.0), isParchment);

  fragColor = vec4(col, 1.0);
}
