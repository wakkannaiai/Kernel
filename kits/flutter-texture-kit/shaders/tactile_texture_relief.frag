#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

// 0,1: uSize | 2,3: uPointer (local px) | 4,5,6: uBaseColor (RGB 0..1)
// 7: uTileScale (px) | 8: uStrength (luminance delta budget 0..0.22)
// 9: uRelief (normal light multiplier 0..1.5)
// 10: uBlendMode (0 = GLSL Relief, 1 = W3C SoftLight, 2 = W3C Overlay)
// 11: uAmbientMode (0 = Pure, 1 = Mica, 2 = Aurora, 3 = Vignette)
uniform vec2 uSize;
uniform vec2 uPointer;
uniform vec3 uBaseColor;
uniform float uTileScale;
uniform float uStrength;
uniform float uRelief;
uniform float uBlendMode;
uniform float uAmbientMode;
uniform sampler2D uTile;

out vec4 fragColor;

float ign(vec2 p) {
  return fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715))));
}

vec3 applyAmbientWash(vec3 baseCol, vec2 uv, vec2 pos, float ambientMode, float isDark) {
  // Mode 1: Mica soft dual-lobe diffusion
  float dA = length((uv - vec2(0.18, 0.16)) * vec2(1.15, 1.0));
  float dB = length((uv - vec2(0.84, 0.80)) * vec2(1.0, 1.2));
  vec3 lightMica = baseCol * (1.0 + 0.032 * exp(-dA * dA * 2.6) - 0.032 * exp(-dB * dB * 2.8));
  vec3 darkMica = baseCol + vec3(0.045, 0.062, 0.088) * exp(-dA * dA * 2.6)
                          + vec3(0.038, 0.028, 0.058) * exp(-dB * dB * 2.8);
  vec3 micaCol = mix(lightMica, darkMica, isDark);

  // Mode 2: Aurora multi-lobe wash (soft teal/indigo/violet)
  float a1 = exp(-pow(length((uv - vec2(0.22, 0.24)) * vec2(1.1, 1.3)) * 1.45, 2.0));
  float a2 = exp(-pow(length((uv - vec2(0.76, 0.30)) * vec2(1.2, 1.1)) * 1.55, 2.0));
  float a3 = exp(-pow(length((uv - vec2(0.50, 0.85)) * vec2(0.9, 1.5)) * 1.45, 2.0));
  vec3 auroraShift = mix(
    vec3(-0.035, 0.017, 0.063) * a1 + vec3(0.045, -0.017, 0.059) * a2 + vec3(-0.025, 0.039, 0.031) * a3,
    vec3(-0.008, 0.042, 0.082) * a1 + vec3(0.052, 0.018, 0.086) * a2 + vec3(0.004, 0.052, 0.046) * a3,
    isDark
  );
  vec3 auroraCol = baseCol + auroraShift;

  // Mode 3: Gallery radial vignette
  float vigR = length((uv - vec2(0.5)) * vec2(1.22, 1.1));
  float vig = smoothstep(0.25, 0.98, vigR);
  vec3 vigCol = baseCol - vec3(mix(0.048, 0.055, isDark) * vig);

  // Anti-banding dither (tiny +/- 1/255 optical noise)
  float dither = (ign(pos) - 0.5) * 0.006;

  vec3 washed = baseCol;
  washed = mix(washed, micaCol + dither, step(0.5, ambientMode));
  washed = mix(washed, auroraCol + dither, step(1.5, ambientMode));
  washed = mix(washed, vigCol + dither, step(2.5, ambientMode));
  float washClamp = mix(0.072, 0.055, isDark);
  return clamp(washed, baseCol - vec3(washClamp), baseCol + vec3(washClamp));
}

vec2 safeTileUv(vec2 uv) {
  return clamp(fract(uv), vec2(0.002), vec2(0.998));
}

float sampleHeight(vec2 uv) {
  return texture(uTile, safeTileUv(uv)).r;
}

vec3 blendSoftLight(vec3 b, vec3 s) {
  vec3 d = mix(
    sqrt(max(b, vec3(0.0))),
    ((16.0 * b - 12.0) * b + 4.0) * b,
    step(b, vec3(0.25))
  );
  vec3 lo = b - (1.0 - 2.0 * s) * b * (1.0 - b);
  vec3 hi = b + (2.0 * s - 1.0) * (d - b);
  return mix(hi, lo, step(s, vec3(0.5)));
}

vec3 blendOverlay(vec3 b, vec3 s) {
  vec3 lo = 2.0 * b * s;
  vec3 hi = 1.0 - 2.0 * (1.0 - b) * (1.0 - s);
  return mix(hi, lo, step(b, vec3(0.5)));
}

void main() {
  vec2 pos = FlutterFragCoord().xy;
  vec2 safeSize = max(uSize, vec2(1.0));
  vec2 uv = pos / safeSize;
  float luma = dot(uBaseColor, vec3(0.2126, 0.7152, 0.0722));
  float isDark = 1.0 - step(0.35, luma);

  vec3 canvasCol = applyAmbientWash(uBaseColor, uv, pos, uAmbientMode, isDark);

  float tilePx = max(uTileScale, 64.0);
  vec2 tiledUv = pos / tilePx;

  float eps = 1.0 / 512.0;
  float texRaw = sampleHeight(tiledUv);
  float hC = texRaw - 0.5;
  float hL = sampleHeight(tiledUv - vec2(eps, 0.0));
  float hR = sampleHeight(tiledUv + vec2(eps, 0.0));
  float hU = sampleHeight(tiledUv - vec2(0.0, eps));
  float hD = sampleHeight(tiledUv + vec2(0.0, eps));

  // Mode 0: Tangent-space normal bump relief driven by pointer + gallery key light
  vec3 normal = normalize(vec3((hL - hR) * 4.5, (hU - hD) * 4.5, 1.0));
  vec3 ptrPos = vec3(clamp(uPointer, vec2(-safeSize.x), safeSize * 2.0), 190.0);
  vec3 surfPos = vec3(pos, 0.0);
  vec3 ptrLight = normalize(ptrPos - surfPos);
  vec3 keyLight = normalize(vec3(-0.35, -0.45, 0.82));
  vec3 lightDir = normalize(mix(keyLight, ptrLight, 0.65));
  vec3 viewDir = vec3(0.0, 0.0, 1.0);
  vec3 halfVec = normalize(lightDir + viewDir);

  float diff = max(dot(normal, lightDir), 0.0);
  float spec = pow(max(dot(normal, halfVec), 0.0), 22.0);
  float reliefAmt = clamp(uRelief, 0.0, 1.6);
  float strength = clamp(uStrength, 0.0, 0.24);

  float microDelta = hC * strength * 2.2;
  float darkLightDelta = (diff - 0.65) * strength * 0.85 * reliefAmt + spec * strength * 1.15 * reliefAmt;
  float lightLightDelta = (diff - 0.72) * strength * 1.30 * reliefAmt + spec * strength * 0.65 * reliefAmt;
  float ptrGlow = exp(-length(pos - clamp(uPointer, vec2(-safeSize.x), safeSize * 2.0)) / max(min(safeSize.x, safeSize.y) * 0.55, 160.0));
  vec3 lightPtrTint = vec3(-0.014, -0.008, 0.010) * ptrGlow * (1.0 - isDark) * reliefAmt;
  vec3 colRelief = clamp(canvasCol + vec3(microDelta + mix(lightLightDelta, darkLightDelta, isDark)) + lightPtrTint, 0.0, 1.0);

  // Mode 1: W3C SoftLight anchored around exact 50% neutral gray (#808080)
  float mixWeight = clamp(strength * 6.5, 0.0, 1.0);
  vec3 sGray = vec3(texRaw);
  vec3 colSoft = mix(canvasCol, blendSoftLight(canvasCol, sGray), mixWeight);
  colSoft = clamp(colSoft, canvasCol - vec3(strength), canvasCol + vec3(strength));

  // Mode 2: W3C Overlay anchored around exact 50% neutral gray (#808080)
  vec3 colOverlay = mix(canvasCol, blendOverlay(canvasCol, sGray), mixWeight * 0.82);
  colOverlay = clamp(colOverlay, canvasCol - vec3(strength), canvasCol + vec3(strength));

  vec3 col = colRelief;
  col = mix(col, colSoft, step(0.5, uBlendMode));
  col = mix(col, colOverlay, step(1.5, uBlendMode));

  fragColor = vec4(clamp(col, 0.0, 1.0), 1.0);
}
