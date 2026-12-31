#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

// 0,1: uSize | 2,3: uPointer (local px) | 4,5,6: uBaseColor (RGB 0..1)
// 7: uScale (0.5..2.0) | 8: uStrength (Delta-L budget 0..0.22)
// 9: uPatternId (-1=L0 Wash Only, 0..17=Patterns) | 10: uAmbientMode (0=Pure,1=Mica,2=Aurora,3=Vignette)
// 11: uTime (seconds)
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

vec3 applyAmbientWash(vec3 baseCol, vec2 uv, vec2 pos, float ambientMode, float isDark) {
  float dA = length((uv - vec2(0.18, 0.16)) * vec2(1.15, 1.0));
  float dB = length((uv - vec2(0.84, 0.80)) * vec2(1.0, 1.2));
  vec3 lightMica = baseCol * (1.0 + 0.022 * exp(-dA * dA * 2.6) - 0.018 * exp(-dB * dB * 2.8));
  vec3 darkMica = baseCol + vec3(0.045, 0.062, 0.088) * exp(-dA * dA * 2.6)
                          + vec3(0.038, 0.028, 0.058) * exp(-dB * dB * 2.8);
  vec3 micaCol = mix(lightMica, darkMica, isDark);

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
  vec3 vigCol = baseCol - vec3(mix(0.048, 0.055, isDark) * vig);

  float dither = (ign(pos) - 0.5) * 0.006;
  vec3 washed = baseCol;
  washed = mix(washed, micaCol + dither, step(0.5, ambientMode));
  washed = mix(washed, auroraCol + dither, step(1.5, ambientMode));
  washed = mix(washed, vigCol + dither, step(2.5, ambientMode));
  return clamp(washed, baseCol - vec3(0.055), baseCol + vec3(0.055));
}

float gridLine(vec2 p, float spacing, float halfWidth) {
  vec2 m = abs(mod(p + spacing * 0.5, spacing) - spacing * 0.5);
  float d = min(m.x, m.y);
  return 1.0 - smoothstep(halfWidth - 0.45, halfWidth + 0.55, d);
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
  float ptrProx = exp(-ptrDist * ptrDist / (220.0 * 220.0));

  // Pattern 0: Dot Matrix (20px * sc)
  float dotStep = 20.0 * sc;
  vec2 dotCell = mod(pos + dotStep * 0.5, dotStep) - dotStep * 0.5;
  float dotMask = 1.0 - smoothstep(0.95, 1.85, length(dotCell));
  float p0 = dotMask * (0.68 + 0.55 * ptrProx);

  // Pattern 1: Architectural Blueprint Grid + Topographic Isolines
  float minorG = gridLine(pos, 24.0 * sc, 0.45) * 0.34;
  float majorG = gridLine(pos, 96.0 * sc, 0.65) * 0.62;
  vec2 crossM = abs(mod(pos + 96.0 * sc * 0.5, 96.0 * sc) - 96.0 * sc * 0.5);
  float crossTick = max(
    (1.0 - smoothstep(0.4, 1.1, crossM.x)) * (1.0 - smoothstep(4.5, 5.5, crossM.y)),
    (1.0 - smoothstep(0.4, 1.1, crossM.y)) * (1.0 - smoothstep(4.5, 5.5, crossM.x))
  ) * 0.85;
  float nField = valueNoise(pos / (125.0 * sc)) * 0.65 + valueNoise(pos / (58.0 * sc) + vec2(4.2, 1.7)) * 0.35;
  float isoWave = abs(fract(nField * 5.0) - 0.5);
  float isoLine = (1.0 - smoothstep(0.025, 0.085, isoWave)) * 0.38;
  float p1 = clamp(max(max(minorG, majorG), max(crossTick, isoLine)), 0.0, 1.0);

  // Pattern 2: Isometric 3-Axis Grid (60 deg)
  float isoSp = 34.0 * sc;
  float axisH = 1.0 - smoothstep(0.35, 1.15, abs(mod(pos.y + isoSp * 0.5, isoSp) - isoSp * 0.5));
  float diagA = pos.x * 0.8660254 + pos.y * 0.5;
  float diagB = pos.x * 0.8660254 - pos.y * 0.5;
  float axisA = 1.0 - smoothstep(0.35, 1.15, abs(mod(diagA + isoSp * 0.5, isoSp) - isoSp * 0.5));
  float axisB = 1.0 - smoothstep(0.35, 1.15, abs(mod(diagB + isoSp * 0.5, isoSp) - isoSp * 0.5));
  float p2 = clamp(max(axisH, max(axisA, axisB)) * (0.58 + 0.35 * ptrProx), 0.0, 1.0);

  // Pattern 3: Tactical HUD Hazard Hatch + Ruler Ticks + Registration Reticles
  float bandStrip = 1.0 - smoothstep(14.0, 16.0, min(pos.y, safeSize.y - pos.y));
  float hatch = (1.0 - smoothstep(0.35, 0.9, abs(fract((pos.x + pos.y) / (10.0 * sc)) - 0.5) * 2.0)) * bandStrip * 0.82;
  float rulerX = (1.0 - smoothstep(0.3, 0.95, abs(mod(pos.x, 12.0 * sc) - 6.0 * sc))) * (1.0 - smoothstep(5.0, 6.2, pos.y));
  float rulerY = (1.0 - smoothstep(0.3, 0.95, abs(mod(pos.y, 12.0 * sc) - 6.0 * sc))) * (1.0 - smoothstep(5.0, 6.2, pos.x));
  float hudStep = 84.0 * sc;
  vec2 hudM = abs(mod(pos + hudStep * 0.5, hudStep) - hudStep * 0.5);
  float hudCross = max(
    (1.0 - smoothstep(0.35, 1.0, hudM.x)) * (1.0 - smoothstep(5.0, 6.2, hudM.y)),
    (1.0 - smoothstep(0.35, 1.0, hudM.y)) * (1.0 - smoothstep(5.0, 6.2, hudM.x))
  ) * 0.72;
  float hudGrid = gridLine(pos, 84.0 * sc, 0.35) * 0.22;
  float p3 = clamp(max(max(hatch, max(rulerX, rulerY)), max(hudCross, hudGrid)), 0.0, 1.0);

  // Pattern 4: Concentric Tactical Radar Reticle + Polar Sweep
  vec2 rCenter = safeSize * 0.5;
  vec2 rVec = pos - rCenter;
  float rDist = length(rVec);
  float rStep = 56.0 * sc;
  float ring = 1.0 - smoothstep(0.45, 1.25, abs(mod(rDist + rStep * 0.5, rStep) - rStep * 0.5));
  float theta = atan(rVec.y, rVec.x);
  float spoke = 1.0 - smoothstep(0.008, 0.028, abs(sin(theta * 6.0)));
  float sweepAng = mod(uTime * 0.65, 6.2831853) - 3.14159265;
  float angDiff = mod(theta - sweepAng + 9.424778, 6.2831853) - 3.14159265;
  float sweepBeam = smoothstep(-0.85, 0.0, angDiff) * step(angDiff, 0.02) * exp(-rDist / (safeSize.x * 0.65));
  float p4 = clamp(ring * 0.58 + spoke * 0.26 + sweepBeam * 0.65, 0.0, 1.0);

  // Pattern 5: Mica Film Grain (Optical anti-banding noise)
  float grainFine = (ign(pos) - 0.5) * 1.15;
  float grainCoarse = (valueNoise(pos * 0.28 / sc) - 0.5) * 0.45;
  float p5 = grainFine * 0.72 + grainCoarse * 0.38;

  // Pattern 6: Aurora Mesh Diffusion (subtle color wave + micro-grain)
  float wA = sin(uv.x * 3.1 + sin(uv.y * 2.4 + uTime * 0.28) * 1.1 + uTime * 0.22);
  float wB = cos(uv.y * 2.8 - uv.x * 1.7 + uTime * 0.18);
  vec3 auroraRgb = mix(
    vec3(-0.35, 0.25, 0.85),
    vec3(0.72, -0.18, 0.65),
    0.5 + 0.5 * wA
  ) * (0.45 + 0.35 * wB) + vec3((ign(pos) - 0.5) * 0.24);

  // Pattern 7: 30-deg Rotated Ben-Day Halftone Print Screen
  float cs = 0.8660254;
  float sn = 0.5;
  vec2 rotPos = mat2(cs, -sn, sn, cs) * pos;
  float htStep = 11.0 * sc;
  vec2 htCell = mod(rotPos + htStep * 0.5, htStep) - htStep * 0.5;
  float waveDensity = 0.24 + 0.52 * (0.5 + 0.5 * sin(uv.x * 4.2 + uv.y * 2.6 + ptrProx * 1.4));
  float dotR = htStep * 0.36 * waveDensity;
  float p7 = 1.0 - smoothstep(dotR - 0.55, dotR + 0.55, length(htCell));

  // Pattern 8: Geometric Micro-Symbol Tile (+, o, diamond, slash)
  float symStep = 44.0 * sc;
  vec2 symPos = pos + vec2(floor(pos.y / symStep) * (symStep * 0.5), 0.0);
  vec2 symIdx = floor(symPos / symStep);
  vec2 symLocal = mod(symPos, symStep) - symStep * 0.5;
  float pick = floor(hash12(symIdx + vec2(7.3, 19.1)) * 4.0);
  float dPlus = min(
    max(abs(symLocal.x) - 4.2 * sc, abs(symLocal.y) - 0.65),
    max(abs(symLocal.y) - 4.2 * sc, abs(symLocal.x) - 0.65)
  );
  float dRing = abs(length(symLocal) - 3.8 * sc) - 0.55;
  float dDiamond = abs(abs(symLocal.x) + abs(symLocal.y) - 4.5 * sc) - 0.55;
  float dSlash = max(abs((symLocal.x + symLocal.y) * 0.7071) - 0.55, abs((symLocal.x - symLocal.y) * 0.7071) - 4.8 * sc);
  float dSym = dPlus;
  dSym = mix(dSym, dRing, step(0.5, pick));
  dSym = mix(dSym, dDiamond, step(1.5, pick));
  dSym = mix(dSym, dSlash, step(2.5, pick));
  float p8 = (1.0 - smoothstep(-0.45, 0.75, dSym)) * 0.68;

  // Pattern 9: Restrained CRT Scanlines + Aperture Grille
  float scanY = 0.5 + 0.5 * sin(pos.y * (3.14159265 / max(1.6 * sc, 1.0)));
  float grilleX = 0.5 + 0.5 * sin(pos.x * 1.15);
  float p9 = ((scanY - 0.5) * 0.9 + (grilleX - 0.5) * 0.22) * 0.85;

  // Pattern 10: Pixel Glitch Matrix (sparse micro-pixels + soft scan strip)
  float pxSz = 10.0 * sc;
  float rowId = floor(pos.y / (pxSz * 1.5));
  float rowNoise = hash12(vec2(rowId, floor(uTime * 1.5)));
  float rowStrip = step(0.91, rowNoise) * (sin(pos.x * 0.08 + uTime * 3.0) * 0.5 + 0.5);
  vec2 pxLocal = mod(pos, pxSz);
  float pxCell = step(hash12(floor(pos / pxSz)), 0.075) *
      step(1.0, pxLocal.x) * step(1.0, pxLocal.y);
  float p10 = clamp(pxCell * 0.62 + rowStrip * 0.52 + ptrProx * (step(0.84, hash12(floor(pos / pxSz) + vec2(3.1))) * 0.35), 0.0, 1.0);

  // Pattern 11: 2x2 Twill Carbon Fiber Weave (anisotropic sheen)
  float cf = 10.0 * sc;
  vec2 cfIdx = floor(pos / cf);
  vec2 cfUv = fract(pos / cf);
  float twill = mod(cfIdx.x + cfIdx.y, 4.0);
  float isWarp = step(twill, 1.5);
  float strandH = sin(cfUv.x * 3.14159265) * isWarp + sin(cfUv.y * 3.14159265) * (1.0 - isWarp);
  float dirSpec = mix(0.65 + 0.35 * sin((ptrSafe.y - pos.y) * 0.012), 0.65 + 0.35 * sin((ptrSafe.x - pos.x) * 0.012), isWarp);
  float p11 = (strandH * dirSpec - 0.52) * 1.25;

  // Pattern 12: Swiss Horological Clous de Paris (hobnail pyramids)
  float clStep = 14.0 * sc;
  vec2 clUv = fract(pos / clStep) - 0.5;
  float ax = abs(clUv.x);
  float ay = abs(clUv.y);
  vec3 pyrN = normalize(mix(
    vec3(sign(clUv.x) * 0.72, 0.0, 0.70),
    vec3(0.0, sign(clUv.y) * 0.72, 0.70),
    step(ax, ay)
  ));
  vec3 lDir = normalize(vec3(clamp((ptrSafe - pos) / 260.0, vec2(-1.2), vec2(1.2)), 1.0));
  vec3 hVec = normalize(lDir + vec3(0.0, 0.0, 1.0));
  float clDiff = dot(pyrN, lDir);
  float clSpec = pow(max(dot(pyrN, hVec), 0.0), 14.0);
  float p12 = (clDiff - 0.62) * 0.95 + clSpec * 0.85;

  // Pattern 13: Fluted Architectural Glass Ribs
  float ribStep = 22.0 * sc;
  float ribU = fract(pos.x / ribStep) * 2.0 - 1.0;
  float ribZ = sqrt(max(1.0 - ribU * ribU * 0.85, 0.05));
  vec3 ribN = normalize(vec3(ribU * 0.92, 0.0, ribZ));
  vec3 ribL = normalize(vec3(clamp((ptrSafe.x - pos.x) / 320.0, -1.3, 1.3), -0.22, 0.95));
  vec3 ribH = normalize(ribL + vec3(0.0, 0.0, 1.0));
  float ribDiff = dot(ribN, ribL);
  float ribSpec = pow(max(dot(ribN, ribH), 0.0), 20.0);
  float p13 = (ribDiff - 0.62) * 0.78 + ribSpec * 0.92;

  // Pattern 14: Voronoi Pebble-Grain Calfskin Leather (convex domes + cursor sheen)
  float pebCellSz = 11.0 * sc;
  vec2 pebCell = floor(pos / pebCellSz);
  vec2 pebLocal = fract(pos / pebCellSz);
  float minDistSq = 8.0;
  vec2 bestDelta = vec2(0.0);
  for (int py = -1; py <= 1; py++) {
    for (int px = -1; px <= 1; px++) {
      vec2 off = vec2(float(px), float(py));
      vec2 rnd = vec2(
        hash12(pebCell + off + vec2(3.1, 7.7)),
        hash12(pebCell + off + vec2(17.3, 5.9))
      );
      vec2 seed = off + 0.16 + rnd * 0.68;
      vec2 d = pebLocal - seed;
      float dSq = dot(d, d);
      if (dSq < minDistSq) {
        minDistSq = dSq;
        bestDelta = d;
      }
    }
  }
  vec3 pebN = normalize(vec3(bestDelta * 1.85, sqrt(max(1.0 - minDistSq * 1.55, 0.08))));
  vec3 pebL = normalize(vec3(clamp((ptrSafe - pos) / 260.0, vec2(-1.2), vec2(1.2)), 1.0));
  vec3 pebH = normalize(pebL + vec3(0.0, 0.0, 1.0));
  float pebDiff = dot(pebN, pebL);
  float pebSpec = pow(max(dot(pebN, pebH), 0.0), 16.0);
  float pebCrease = smoothstep(0.18, 0.44, sqrt(minDistSq));
  float p14 = (pebDiff - 0.62) * 0.85 + pebSpec * 0.65 - pebCrease * 0.42;

  // Pattern 15: Japanese Seigaiha Overlapping Concentric Wave Scales
  float fanR = 32.0 * sc;
  float fanW = fanR * 2.0;
  float fanH = fanR * 0.5;
  float sgVal = 0.0;
  for (int rowOff = -1; rowOff <= 2; rowOff++) {
    float rIdx = floor(pos.y / fanH) + float(rowOff);
    float shiftX = mod(abs(rIdx), 2.0) * fanR;
    float cX = (floor((pos.x - shiftX) / fanW) + 0.5) * fanW + shiftX;
    float cY = rIdx * fanH;
    float dFan = length(pos - vec2(cX, cY));
    if (dFan <= fanR) {
      float ringF = fract(dFan / (fanR * 0.25));
      float arcLine = 1.0 - smoothstep(0.06, 0.20, abs(ringF - 0.5));
      float outerRim = (1.0 - smoothstep(fanR - 1.4, fanR, dFan)) * smoothstep(fanR - 2.6, fanR - 0.7, dFan);
      sgVal = clamp(arcLine * 0.62 + outerRim * 0.52 - 0.14 * (dFan / fanR), 0.0, 1.0);
    }
  }
  float p15 = (sgVal - 0.24) * 1.15;

  // Pattern 16: Swiss Banknote Guilloche Engraved Curves
  float gFreqX = 0.055 / sc;
  float gFreqY = 0.085 / sc;
  float gWaveA = sin(pos.x * gFreqX + sin(pos.y * gFreqY) * 1.45);
  float gWaveB = sin(pos.x * gFreqX - sin(pos.y * gFreqY + 1.57) * 1.45 + 1.05);
  float gWaveC = cos(pos.y * gFreqX * 0.95 + sin(pos.x * gFreqY * 0.8) * 1.3);
  float gLineA = 1.0 - smoothstep(0.04, 0.16, abs(gWaveA));
  float gLineB = 1.0 - smoothstep(0.04, 0.16, abs(gWaveB));
  float gLineC = 1.0 - smoothstep(0.05, 0.18, abs(gWaveC));
  float p16 = (max(max(gLineA, gLineB), gLineC * 0.72) - 0.22) * 0.95;

  // Pattern 17: Risograph Soy-Ink Stencil Stipple Grain
  vec2 risoRot = mat2(0.809, -0.588, 0.588, 0.809) * pos;
  float risoStep = 7.0 * sc;
  vec2 risoIdx = floor(risoRot / risoStep);
  vec2 risoJitter = vec2(hash12(risoIdx), hash12(risoIdx + vec2(9.2, 4.7))) * 0.34 - 0.17;
  vec2 risoLocal = fract(risoRot / risoStep) - 0.5 - risoJitter;
  float risoDot = 1.0 - smoothstep(0.14, 0.28, length(risoLocal));
  float risoMask = step(0.32, hash12(risoIdx + vec2(15.4, 2.3)));
  float risoPaper = (ign(pos) - 0.5) * 0.85;
  float p17 = risoDot * risoMask * 0.62 + risoPaper * 0.58 - 0.12;

  // Dispatch delta across pattern IDs -1..17
  float delta = p0 * inkSign;
  delta = mix(delta, p1 * inkSign, step(0.5, uPatternId));
  delta = mix(delta, p2 * inkSign, step(1.5, uPatternId));
  delta = mix(delta, p3 * inkSign, step(2.5, uPatternId));
  delta = mix(delta, p4 * inkSign, step(3.5, uPatternId));
  delta = mix(delta, p5, step(4.5, uPatternId));
  delta = mix(delta, p7 * inkSign, step(6.5, uPatternId));
  delta = mix(delta, p8 * inkSign, step(7.5, uPatternId));
  delta = mix(delta, p9, step(8.5, uPatternId));
  delta = mix(delta, p10 * inkSign, step(9.5, uPatternId));
  delta = mix(delta, p11, step(10.5, uPatternId));
  delta = mix(delta, p12, step(11.5, uPatternId));
  delta = mix(delta, p13, step(12.5, uPatternId));
  delta = mix(delta, p14, step(13.5, uPatternId));
  delta = mix(delta, p15 * inkSign, step(14.5, uPatternId));
  delta = mix(delta, p16 * inkSign, step(15.5, uPatternId));
  delta = mix(delta, p17, step(16.5, uPatternId));
  delta *= step(-0.5, uPatternId);

  vec3 col = clamp(canvasCol + vec3(delta * strength), 0.0, 1.0);
  float isAurora = step(5.5, uPatternId) * (1.0 - step(6.5, uPatternId));
  col = mix(col, clamp(canvasCol + auroraRgb * strength * 1.15, 0.0, 1.0), isAurora);

  fragColor = vec4(col, 1.0);
}
