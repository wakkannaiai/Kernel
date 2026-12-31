#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

// TextMeshPro (TMP)-style 5-layer stylized typography fragment shader powered by a cached
// zero-atlas Signed JFA+1 distance field (pure float math, zero dFdx/dFdy/fwidth, single exit).
//
// Uniform indices (0..42 = 43 floats, sampler 0 = uJfaTex):
//   0,1:    uSize (logical padded size)
//   2,3:    uTexSize (texel size of uJfaTex)
//   4:      uScale (texels per logical px)
//   5:      uTime (seconds)
//   6,7:    uPointer (local logical px)
//   8:      uDark (0.0 = light, 1.0 = dark)
//   9:      uFaceMode (0=solid, 1=gradient, 2=brushed metal, 3=24K gold foil, 4=iridescence, 5=riso halftone)
//   10:     uFaceDilate (logical px)
//   11:     uFaceSoftness (logical px)
//   12..14: uFaceRgb
//   15..17: uFaceSecondaryRgb
//   18:     uOutlineWidth (logical px, pure outward to avoid CJK stroke erosion)
//   19:     uOutlineSoftness (logical px)
//   20..22: uOutlineRgb
//   23:     uBevelWidth (logical px)
//   24:     uBevelDepth (+ raised emboss, - debossed letterpress)
//   25:     uBevelRoundness (0=sharp chamfer, 1=rounded pillow)
//   26:     uLightAngle (radians)
//   27,28:  uUnderlayOffset (logical px)
//   29:     uUnderlayDilate (logical px)
//   30:     uUnderlaySoftness (logical px)
//   31..33: uUnderlayRgb
//   34:     uUnderlayOpacity (0..1)
//   35:     uGlowOffset (logical px)
//   36:     uGlowInner (logical px)
//   37:     uGlowOuter (logical px)
//   38:     uGlowPower (falloff exponent)
//   39..41: uGlowRgb
//   42:     uGlowIntensity (0..2)
uniform vec2 uSize;
uniform vec2 uTexSize;
uniform float uScale;
uniform float uTime;
uniform vec2 uPointer;
uniform float uDark;

uniform float uFaceMode;
uniform float uFaceDilate;
uniform float uFaceSoftness;
uniform vec3 uFaceRgb;
uniform vec3 uFaceSecondaryRgb;

uniform float uOutlineWidth;
uniform float uOutlineSoftness;
uniform vec3 uOutlineRgb;

uniform float uBevelWidth;
uniform float uBevelDepth;
uniform float uBevelRoundness;
uniform float uLightAngle;

uniform vec2 uUnderlayOffset;
uniform float uUnderlayDilate;
uniform float uUnderlaySoftness;
uniform vec3 uUnderlayRgb;
uniform float uUnderlayOpacity;

uniform float uGlowOffset;
uniform float uGlowInner;
uniform float uGlowOuter;
uniform float uGlowPower;
uniform vec3 uGlowRgb;
uniform float uGlowIntensity;

uniform sampler2D uJfaTex;

out vec4 fragColor;

float decOff(float v) {
  return (v * 255.0 - 127.0) * 0.5;
}

vec3 toLinear(vec3 c) {
  return pow(max(c, vec3(0.0001)), vec3(2.2));
}

vec3 toSrgb(vec3 c) {
  return pow(max(c, vec3(0.0001)), vec3(1.0 / 2.2));
}

float hash12(vec2 p) {
  vec3 p3 = fract(vec3(p.xyx) * 0.1031);
  p3 += dot(p3, p3.yzx + 33.33);
  return fract((p3.x + p3.y) * p3.z);
}

vec4 compOver(vec4 top, vec4 bot) {
  return vec4(top.rgb + bot.rgb * (1.0 - top.a), top.a + bot.a * (1.0 - top.a));
}

float sampleSdTexel(vec2 ti, vec2 safeTex, float safeScale) {
  vec2 c = clamp(ti, vec2(0.0), safeTex - vec2(1.0));
  vec4 d = texture(uJfaTex, (c + 0.5) / safeTex);
  float distTex = (d.r > 0.0019) ? length(vec2(decOff(d.r), decOff(d.g))) : 64.0;
  float sgn = (d.b >= 0.5) ? -1.0 : 1.0;
  return (sgn * distTex) / safeScale;
}

float sampleSdBilinear(vec2 tp, vec2 safeTex, float safeScale) {
  vec2 p = tp - vec2(0.5);
  vec2 i0 = floor(p);
  vec2 f = fract(p);
  float s00 = sampleSdTexel(i0, safeTex, safeScale);
  float s10 = sampleSdTexel(i0 + vec2(1.0, 0.0), safeTex, safeScale);
  float s01 = sampleSdTexel(i0 + vec2(0.0, 1.0), safeTex, safeScale);
  float s11 = sampleSdTexel(i0 + vec2(1.0, 1.0), safeTex, safeScale);
  return mix(mix(s00, s10, f.x), mix(s01, s11, f.x), f.y);
}

vec3 evalFaceColor(vec2 pos, vec2 uv, vec2 safeSize, float isDark) {
  vec2 ptrUv = clamp(uPointer / safeSize, vec2(-0.4), vec2(1.4));
  float diag = uv.x * 0.72 + uv.y * 0.52;
  float sweep = ptrUv.x * 0.75 + ptrUv.y * 0.35 + uTime * 0.22;
  float waveA = 0.5 + 0.5 * sin((diag - sweep) * 6.2831853);
  float waveB = 0.5 + 0.5 * sin((diag * 1.9 + sweep * 0.65) * 3.14159265);
  float glint = pow(0.5 + 0.5 * sin((diag * 1.1 - sweep * 0.9) * 3.14159265), 6.0);
  float brush = (hash12(vec2(floor(pos.x * 0.045), floor(pos.y * 1.25))) - 0.5) * 0.075;

  // Mode 0: Solid face
  vec3 cSolid = uFaceRgb;

  // Mode 1: Vertical gradient
  vec3 cGrad = mix(uFaceRgb, uFaceSecondaryRgb, smoothstep(0.05, 0.95, uv.y));

  // Mode 2: Anisotropic brushed metal
  float metalSweep = exp(-pow((uv.x * 0.85 + uv.y * 0.35 - (ptrUv.x * 0.75 + 0.12)) * 3.6, 2.0));
  vec3 mBase = mix(uFaceSecondaryRgb, uFaceRgb, smoothstep(0.0, 0.85, 1.0 - uv.y * 0.7 + metalSweep * 0.5));
  vec3 cMetal = mBase + vec3(brush) + mix(uFaceRgb, vec3(1.0), 0.55) * (glint * 0.28 + metalSweep * 0.22);

  // Mode 3: 24K brushed gold foil (balanced for dark and light backgrounds)
  vec3 gLow = mix(uFaceSecondaryRgb * 0.88, uFaceSecondaryRgb, isDark);
  vec3 gMid = uFaceRgb;
  vec3 gHigh = mix(uFaceRgb, vec3(1.0, 0.97, 0.84), mix(0.68, 0.82, isDark));
  vec3 cGold = mix(gLow, gMid, smoothstep(0.08, 0.88, waveA * 0.72 + waveB * 0.28));
  cGold = mix(cGold, gHigh, clamp(glint * 0.78 + waveB * 0.12, 0.0, 0.92));
  cGold += vec3(brush * 0.85);

  // Mode 4: Thin-film iridescence
  float iriPhase = diag * 0.95 - dot(ptrUv, vec2(0.45, 0.30)) + uTime * 0.14;
  vec3 spec = 0.5 + 0.5 * cos(6.2831853 * (iriPhase + vec3(0.0, 0.33, 0.67)));
  vec3 cIri = mix(uFaceRgb, mix(spec, vec3(1.0), glint * 0.45), mix(0.58, 0.68, isDark)) + vec3(brush * 0.55);

  // Mode 5: Risograph halftone dots overprint
  float c = 0.866025;
  float s = 0.5;
  vec2 hCell = fract((mat2(c, -s, s, c) * pos) / 4.2) - 0.5;
  float hRad = 0.34 * sqrt(clamp(uv.y * 0.85 + 0.15, 0.0, 1.0));
  float hDot = 1.0 - smoothstep(hRad - 0.08, hRad + 0.08, length(hCell));
  vec3 cRiso = mix(uFaceRgb, uFaceSecondaryRgb, hDot * 0.48);

  vec3 col = cSolid;
  col = mix(col, cGrad, step(0.5, uFaceMode));
  col = mix(col, cMetal, step(1.5, uFaceMode));
  col = mix(col, cGold, step(2.5, uFaceMode));
  col = mix(col, cIri, step(3.5, uFaceMode));
  col = mix(col, cRiso, step(4.5, uFaceMode));
  return clamp(col, 0.0, 1.0);
}

void main() {
  vec2 safeSize = max(uSize, vec2(1.0));
  vec2 safeTex = max(uTexSize, vec2(1.0));
  float safeScale = max(uScale, 0.5);
  vec2 pos = FlutterFragCoord().xy;
  vec2 uv = clamp(pos / safeSize, vec2(0.0001), vec2(0.9999));
  vec2 tp = pos * safeScale;
  float isDark = step(0.5, uDark);

  float origAlpha = texture(uJfaTex, uv).b;
  float sdPx = sampleSdBilinear(tp, safeTex, safeScale);
  float dFace = sdPx - uFaceDilate;

  // 1. Underlay (drop shadow / solid 3D offset / second sticker layer)
  vec4 acc = vec4(0.0);
  if (uUnderlayOpacity > 0.001) {
    float sdU = sampleSdBilinear(tp - uUnderlayOffset * safeScale, safeTex, safeScale);
    float dU = sdU - uUnderlayDilate;
    float uSoft = max(uUnderlaySoftness, 0.35);
    float uAlpha = smoothstep(uSoft + 0.5, -uSoft - 0.5, dU) * clamp(uUnderlayOpacity, 0.0, 1.0);
    acc = compOver(vec4(uUnderlayRgb * uAlpha, uAlpha), acc);
  }

  // 2. Glow (TMP asymmetric inner/outer power falloff)
  if (uGlowIntensity > 0.001) {
    float gDist = abs(sdPx - uGlowOffset);
    float gSpan = sdPx < uGlowOffset ? max(uGlowInner, 0.5) : max(uGlowOuter, 0.5);
    float gNorm = clamp(gDist / gSpan, 0.0, 1.0);
    float gPow = max(uGlowPower, 0.35);
    float gAlpha = clamp(pow(1.0 - gNorm, gPow) * uGlowIntensity, 0.0, 1.0);
    vec3 gCol = mix(uGlowRgb, vec3(1.0), pow(1.0 - gNorm, gPow * 2.2) * 0.32);
    acc = compOver(vec4(gCol * gAlpha, gAlpha), acc);
  }

  // 3. Outline (pure outward from dFace so dense CJK strokes never erode)
  if (uOutlineWidth > 0.001) {
    float oSoft = max(uOutlineSoftness, 0.25);
    float oAlpha = smoothstep(uOutlineWidth + oSoft + 0.5, uOutlineWidth - oSoft - 0.5, dFace);
    acc = compOver(vec4(uOutlineRgb * oAlpha, oAlpha), acc);
  }

  // 4. Face + TMP Bevel / Letterpress Lighting (Linear sRGB)
  float fSoft = max(uFaceSoftness, 0.0);
  float sdfFaceAlpha = smoothstep(fSoft + 0.5, -fSoft - 0.5, dFace);
  float useNative = (abs(uFaceDilate) < 0.02 && uFaceSoftness < 0.02) ? 1.0 : 0.0;
  float faceAlpha = mix(sdfFaceAlpha, origAlpha, useNative);

  if (faceAlpha > 0.001) {
    vec3 faceRgb = evalFaceColor(pos, uv, safeSize, isDark);

    if (abs(uBevelDepth) > 0.001 && uBevelWidth > 0.05) {
      float gx = sampleSdBilinear(tp + vec2(1.1, 0.0), safeTex, safeScale) -
                 sampleSdBilinear(tp - vec2(1.1, 0.0), safeTex, safeScale);
      float gy = sampleSdBilinear(tp + vec2(0.0, 1.1), safeTex, safeScale) -
                 sampleSdBilinear(tp - vec2(0.0, 1.1), safeTex, safeScale);
      vec2 grad = vec2(gx, gy);
      float gLen = length(grad);
      vec2 nXY = gLen > 0.0005 ? (grad / gLen) : vec2(0.0);

      // Inside distance normalized along bevel band [0 at edge .. 1 at flat crest]
      float t = clamp(-dFace / max(uBevelWidth, 0.25), 0.0, 1.0);
      float roundSlope = cos(t * 1.5707963);
      float chamferSlope = 1.0 - smoothstep(0.68, 1.0, t);
      float slope = mix(chamferSlope, roundSlope, clamp(uBevelRoundness, 0.0, 1.0));
      float depthSign = uBevelDepth < 0.0 ? -1.0 : 1.0;
      float bevelMag = min(abs(uBevelDepth), 2.5);

      vec3 normal = normalize(vec3(nXY * (slope * bevelMag * 1.85 * depthSign), 1.0));
      vec3 lightDir = normalize(vec3(cos(uLightAngle), sin(uLightAngle), 0.72));
      float ndl = dot(normal, lightDir);
      vec3 halfVec = normalize(lightDir + vec3(0.0, 0.0, 1.0));
      float spec = pow(max(dot(normal, halfVec), 0.0), 18.0);

      // Letterpress deboss adds inner-lip occlusion on the light-facing edge
      vec3 fLin = toLinear(faceRgb);
      float rimHi = max(ndl - 0.56, 0.0) * 1.55;
      float rimSh = max(0.56 - ndl, 0.0) * 1.35;
      float lipShade = (depthSign < 0.0) ? (1.0 - smoothstep(0.0, 0.75, t)) * 0.45 : 0.0;

      fLin = fLin * (1.0 - rimSh * mix(0.45, 0.58, isDark) - lipShade * mix(0.55, 0.72, isDark));
      fLin += mix(vec3(1.0, 0.98, 0.94), fLin + vec3(0.35), 0.42) *
              (rimHi * mix(0.32, 0.42, isDark) + spec * mix(0.28, 0.44, isDark) * slope);
      faceRgb = clamp(toSrgb(clamp(fLin, 0.0, 1.0)), 0.0, 1.0);
    }

    acc = compOver(vec4(faceRgb * faceAlpha, faceAlpha), acc);
  }

  fragColor = clamp(acc, 0.0, 1.0);
}
