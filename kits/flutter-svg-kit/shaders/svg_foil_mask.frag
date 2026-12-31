#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

// 0,1: uSize | 2: uTime | 3,4: uPointer (0..1 global) | 5: uMode
// 6: uDark | 7,8,9: uAccent (RGB 0..1) | 10: uSheen | 11: uHueShift (0..1)
uniform vec2 uSize;
uniform float uTime;
uniform vec2 uPointer;
uniform float uMode;
uniform float uDark;
uniform vec3 uAccent;
uniform float uSheen;
uniform float uHueShift;

out vec4 fragColor;

float hash12(vec2 p) {
  vec3 p3 = fract(vec3(p.xyx) * 0.1031);
  p3 += dot(p3, p3.yzx + 33.33);
  return fract((p3.x + p3.y) * p3.z);
}

vec3 rotateHue(vec3 col, float angle) {
  vec3 k = vec3(0.57735027);
  float c = cos(angle);
  float s = sin(angle);
  return col * c + cross(k, col) * s + k * dot(k, col) * (1.0 - c);
}

void main() {
  vec2 pos = FlutterFragCoord().xy;
  vec2 safeSize = max(uSize, vec2(1.0));
  vec2 uv = pos / safeSize;

  float isDark = step(0.5, uDark);
  float sheenAmt = clamp(uSheen, 0.25, 1.8);
  vec2 ptr = clamp(uPointer, vec2(0.0), vec2(1.0));

  // Diagonal periodic coordinates so highlights stay rich at any layer origin
  float diag = uv.x * 0.78 + uv.y * 0.62;
  float sweepPos = ptr.x * 0.85 + ptr.y * 0.45 + uTime * 0.24;
  float waveA = 0.5 + 0.5 * sin((diag - sweepPos) * 3.14159265 * 2.0);
  float waveB = 0.5 + 0.5 * sin((diag * 1.9 + sweepPos * 0.72 + uv.x * 0.35) * 3.14159265);

  // Tight specular glint streak that sweeps smoothly across the foil
  float glintBase = 0.5 + 0.5 * sin((diag * 1.15 - sweepPos * 0.9) * 3.14159265);
  float glint = pow(glintBase, 7.0) * sheenAmt;
  float secondaryGlint = pow(0.5 + 0.5 * sin((uv.x * 0.9 - uv.y * 0.7 + ptr.x * 0.6 - uTime * 0.16) * 3.14159265), 10.0) * sheenAmt;

  // Fine diagonal anisotropic brushed foil micro-grain
  float grainCoordA = floor((pos.x * 0.72 + pos.y * 0.68) * 0.04);
  float grainCoordB = floor((pos.y * 0.72 - pos.x * 0.68) * 1.15);
  float brush = (hash12(vec2(grainCoordA, grainCoordB)) - 0.5) * 0.065;

  // Mode 0: 24K Brushed Gold Foil (烫金)
  vec3 goldDarkLow = vec3(0.56, 0.35, 0.06);
  vec3 goldDarkMid = vec3(0.95, 0.74, 0.24);
  vec3 goldDarkHigh = vec3(1.00, 0.96, 0.80);
  vec3 goldLightLow = vec3(0.40, 0.24, 0.03);
  vec3 goldLightMid = vec3(0.76, 0.52, 0.08);
  vec3 goldLightHigh = vec3(0.97, 0.81, 0.34);

  vec3 gLow = mix(goldLightLow, goldDarkLow, isDark);
  vec3 gMid = mix(goldLightMid, goldDarkMid, isDark);
  vec3 gHigh = mix(goldLightHigh, goldDarkHigh, isDark);
  vec3 colGold = mix(gLow, gMid, smoothstep(0.08, 0.88, waveA * 0.75 + waveB * 0.25));
  colGold = mix(colGold, gHigh, clamp(glint * 0.85 + secondaryGlint * 0.35, 0.0, 1.0));
  colGold += vec3(brush) * mix(0.7, 1.0, isDark);

  // Mode 1: Thin-Film Iridescence (虹彩)
  float iriPhase = uHueShift + diag * 0.82 - dot(ptr, vec2(0.52, 0.34)) + uTime * 0.11;
  vec3 spectrum = 0.52 + 0.48 * cos(6.2831853 * (iriPhase + vec3(0.0, 0.33, 0.67)));
  vec3 spectrumAlt = 0.55 + 0.45 * cos(6.2831853 * (iriPhase + 0.22 + vec3(0.15, 0.48, 0.82)));
  vec3 iriBase = mix(spectrum, spectrumAlt, waveB * 0.45);
  vec3 iriDark = mix(iriBase * 0.72 + vec3(0.10, 0.13, 0.18), vec3(0.96, 0.98, 1.0), clamp(glint * 0.58 + secondaryGlint * 0.28, 0.0, 0.88));
  vec3 iriLight = mix(iriBase * 0.74 + vec3(0.04), vec3(0.98, 0.99, 1.0), clamp(glint * 0.42, 0.0, 0.62));
  vec3 colIri = mix(iriLight, iriDark, isDark) + vec3(brush * 0.8);

  // Mode 2: Custom RGB/HSL Anodized Metallic (金属调色)
  vec3 acc = clamp(uAccent, vec3(0.04), vec3(1.0));
  vec3 metalLow = mix(acc * 0.40, acc * 0.48, isDark);
  vec3 metalMid = mix(acc * 0.88, mix(acc, vec3(0.96), 0.22), isDark);
  vec3 metalHigh = mix(mix(acc, vec3(1.0), 0.62), mix(acc, vec3(1.0), 0.80), isDark);
  vec3 colMetal = mix(metalLow, metalMid, smoothstep(0.06, 0.9, waveA * 0.7 + waveB * 0.3));
  colMetal = mix(colMetal, metalHigh, clamp(glint * 0.78 + secondaryGlint * 0.32, 0.0, 1.0));
  colMetal += vec3(brush * 1.1);

  // Mode 3: Liquid Aurora Foil (极光流彩)
  vec3 compA = clamp(rotateHue(acc, 1.05), vec3(0.0), vec3(1.0));
  vec3 compB = clamp(rotateHue(acc, -1.25), vec3(0.0), vec3(1.0));
  float ribbonA = 0.5 + 0.5 * sin((uv.x * 2.4 + sin(uv.y * 3.14159265 + uTime * 0.35) * 0.65 - ptr.x * 1.4 + uTime * 0.28) * 2.1);
  float ribbonB = 0.5 + 0.5 * cos((uv.y * 2.2 - uv.x * 1.3 + ptr.y * 1.1 - uTime * 0.22) * 2.4);
  vec3 auroraRaw = mix(acc, compA, smoothstep(0.12, 0.88, ribbonA));
  auroraRaw = mix(auroraRaw, compB, smoothstep(0.25, 0.92, ribbonB) * 0.58);
  vec3 auroraDark = mix(auroraRaw * 0.95 + vec3(0.05), vec3(0.94, 0.99, 1.0), clamp(glint * 0.56 + secondaryGlint * 0.26, 0.0, 0.85));
  vec3 auroraLight = mix(auroraRaw * 0.72 + vec3(0.03), vec3(0.97, 0.99, 1.0), clamp(glint * 0.38, 0.0, 0.58));
  vec3 colAurora = mix(auroraLight, auroraDark, isDark) + vec3(brush * 0.65);

  // Smooth selector over integer uMode (0, 1, 2, 3)
  vec3 col = colGold;
  col = mix(col, colIri, step(0.5, uMode));
  col = mix(col, colMetal, step(1.5, uMode));
  col = mix(col, colAurora, step(2.5, uMode));

  fragColor = vec4(clamp(col, 0.0, 1.0), 1.0);
}
