#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

// Uniform indices:
// 0,1: uSize (logical px)
// 2:   uTime (seconds)
// 3,4: uPointer (local px)
// 5:   uCornerRadius (default 10.0)
// 6:   uDark (0.0 = light, 1.0 = dark)
// 7:   uWarp (domain warp fluidity, default 1.0)
// 8:   uGlass (Fresnel rim + specular sweep strength, default 1.0)
// 9..11: uBaseRgb | 12..14: uAccentRgb | 15..17: uAccent2Rgb
uniform vec2 uSize;
uniform float uTime;
uniform vec2 uPointer;
uniform float uCornerRadius;
uniform float uDark;
uniform float uWarp;
uniform float uGlass;
uniform vec3 uBaseRgb;
uniform vec3 uAccentRgb;
uniform vec3 uAccent2Rgb;

out vec4 fragColor;

float hash21(vec2 p) {
  p = fract(p * vec2(123.34, 456.21));
  p += dot(p, p + 45.32);
  return fract(p.x * p.y);
}

float vnoise(vec2 p) {
  vec2 i = floor(p);
  vec2 f = fract(p);
  vec2 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
  float a = hash21(i);
  float b = hash21(i + vec2(1.0, 0.0));
  float c = hash21(i + vec2(0.0, 1.0));
  float d = hash21(i + vec2(1.0, 1.0));
  return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm2(vec2 p) {
  float value = 0.56 * vnoise(p);
  p = mat2(1.6, 1.2, -1.2, 1.6) * p + vec2(1.7, 9.2);
  value += 0.44 * vnoise(p);
  return value;
}

float sdRoundedBox(vec2 p, vec2 b, float r) {
  vec2 q = abs(p) - b + vec2(r);
  return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r;
}

float interleavedGradientNoise(vec2 pixel) {
  return fract(52.9829189 * fract(dot(pixel, vec2(0.06711056, 0.00583715))));
}

void main() {
  vec2 pos = FlutterFragCoord().xy;
  vec2 safeSize = max(uSize, vec2(1.0));
  vec2 uv = pos / safeSize;

  float r = min(uCornerRadius, min(safeSize.x, safeSize.y) * 0.5 - 1.0);
  float d = sdRoundedBox(pos - safeSize * 0.5, safeSize * 0.5 - vec2(0.5), max(r, 0.0));
  float alpha = 1.0 - smoothstep(-0.5, 0.75, d);

  vec4 result = vec4(0.0);
  if (alpha > 0.001) {
    float aspect = safeSize.x / safeSize.y;
    vec2 p = vec2((uv.x - 0.5) * aspect * 1.4, (uv.y - 0.5) * 1.4);

    // Subtle radial liquid lensing pull near cursor
    vec2 pNorm = uPointer / safeSize;
    vec2 toPtr = uv - pNorm;
    float ptrDist = length(toPtr * vec2(aspect, 1.0));
    float lens = exp(-ptrDist * 3.8) * clamp(uGlass, 0.0, 2.0);
    p -= toPtr * lens * 0.28;

    float t = uTime * 0.22;
    float warp = clamp(uWarp, 0.0, 2.0);

    // 2-stage domain warping
    vec2 q = vec2(
      fbm2(p + vec2(t * 0.65, -t * 0.35)),
      fbm2(p + vec2(-t * 0.42, t * 0.55) + vec2(5.2, 1.3))
    );
    float field = fbm2(p + q * (1.25 * warp) + vec2(t * 0.25, -t * 0.2));

    // Theme-derived aurora palette keeping foreground text contrast clear
    vec3 d0 = uBaseRgb * 0.78;
    vec3 d1 = mix(uBaseRgb, uAccentRgb, 0.30);
    vec3 d2 = mix(uBaseRgb, uAccent2Rgb, 0.26);
    vec3 d3 = mix(uBaseRgb, mix(uAccentRgb, uAccent2Rgb, 0.5), 0.22);

    vec3 darkCol = mix(d0, d1, smoothstep(0.18, 0.62, field) * 0.80);
    darkCol = mix(darkCol, d2, smoothstep(0.28, 0.76, q.x) * 0.56);
    darkCol = mix(darkCol, d3, smoothstep(0.32, 0.80, q.y) * 0.48);

    float ribbon = exp(-pow((uv.x - 0.74 - 0.14 * sin(t * 0.8 + uv.y * 2.4)) * 3.1, 2.0));
    darkCol = mix(darkCol, mix(uBaseRgb, uAccentRgb, 0.34), ribbon * 0.26);

    vec3 l0 = mix(uBaseRgb, vec3(1.0), 0.18);
    vec3 l1 = mix(uBaseRgb, uAccentRgb, 0.22);
    vec3 l2 = mix(uBaseRgb, uAccent2Rgb, 0.19);
    vec3 l3 = mix(uBaseRgb, mix(uAccentRgb, uAccent2Rgb, 0.5), 0.16);

    vec3 lightCol = mix(l0, l1, smoothstep(0.16, 0.60, field) * 0.85);
    lightCol = mix(lightCol, l2, smoothstep(0.28, 0.78, q.x) * 0.62);
    lightCol = mix(lightCol, l3, smoothstep(0.34, 0.82, q.y) * 0.54);
    lightCol = mix(lightCol, mix(uBaseRgb, uAccentRgb, 0.28), ribbon * 0.30);

    float isDark = step(0.5, uDark);

    // Optical Fresnel inner bevel rim derived from accent + neutral white
    float glass = clamp(uGlass, 0.0, 2.0);
    float rimBand = (1.0 - smoothstep(0.0, 2.2, abs(d)));
    float topLeftBias = smoothstep(1.15, 0.0, uv.x * 0.6 + uv.y * 0.95);
    float sweepPos = fract(uTime * 0.09) * 1.9 - 0.45;
    float sweep = exp(-pow((uv.x * 0.8 + uv.y * 0.35 - sweepPos) * 4.8, 2.0)) * 0.12;

    vec3 darkRimCol = mix(uAccentRgb, vec3(1.0), 0.48);
    vec3 darkFinal = darkCol;
    darkFinal += darkRimCol * 0.62 * rimBand * (0.48 + 0.52 * topLeftBias) * glass;
    darkFinal += mix(vec3(1.0), uAccentRgb, 0.25) * sweep * 0.22 * glass;
    darkFinal += mix(uAccentRgb, vec3(1.0), 0.35) * 0.10 * lens;

    // Light mode uses saturated accent-tinted mix() so Fresnel rim and flowing sweep remain legible without white clipping.
    vec3 lightRimCol = mix(uAccentRgb, vec3(0.22, 0.26, 0.34), 0.25);
    vec3 lightFinal = mix(lightCol, lightRimCol, clamp(rimBand * (0.50 + 0.50 * topLeftBias) * 0.48 * glass, 0.0, 0.65));
    lightFinal = mix(lightFinal, mix(uAccentRgb, uAccent2Rgb, 0.35), clamp(sweep * 1.55 * glass, 0.0, 0.28));
    lightFinal = mix(lightFinal, mix(uAccentRgb, vec3(1.0), 0.18), clamp(lens * 0.16, 0.0, 0.22));

    vec3 col = mix(lightFinal, darkFinal, isDark);

    // Fine anti-banding micro-grain
    float ign = interleavedGradientNoise(pos) - 0.5;
    col += ign * 0.020;
    col = clamp(col, 0.0, 1.0);
    result = vec4(col * alpha, alpha);
  }

  fragColor = result;
}
