#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

// 0,1: uSize | 2: uTime | 3: uCurvature | 4: uScanlineStrength | 5: uChromatic
uniform vec2 uSize;
uniform float uTime;
uniform float uCurvature;
uniform float uScanlineStrength;
uniform float uChromatic;
uniform sampler2D uTexture;

out vec4 fragColor;

vec2 warpCrtUv(vec2 uv, float curv) {
  vec2 cc = uv * 2.0 - 1.0;
  float r2 = dot(cc, cc);
  cc *= 1.0 + r2 * curv * 0.14;
  return cc * 0.5 + 0.5;
}

vec2 safeUv(vec2 uv) {
  return clamp(uv, vec2(0.001), vec2(0.999));
}

void main() {
  vec2 pos = FlutterFragCoord().xy;
  vec2 safeSize = max(uSize, vec2(1.0));
  vec2 uv = pos / safeSize;

  float curv = clamp(uCurvature, 0.0, 1.5);
  vec2 warped = warpCrtUv(uv, curv);

  float insideX = step(0.0, warped.x) * step(warped.x, 1.0);
  float insideY = step(0.0, warped.y) * step(warped.y, 1.0);
  float edgeDist = min(min(warped.x, 1.0 - warped.x), min(warped.y, 1.0 - warped.y));
  float mask = insideX * insideY * smoothstep(0.0, 0.008, edgeDist);

  vec3 bezel = vec3(0.032, 0.036, 0.044);
  float bevelGlow = exp(-pow(max(-edgeDist, 0.0) * 55.0, 2.0)) * 0.08;
  vec3 bezelCol = bezel + vec3(bevelGlow);

  vec2 delta = warped - vec2(0.5);
  float r = length(delta);
  float ca = clamp(uChromatic, 0.0, 2.0) * 0.0028 * (0.35 + r * 1.4);

  vec2 baseUv = safeUv(warped);
  vec4 centerTex = texture(uTexture, baseUv);
  float chR = texture(uTexture, safeUv(warped + delta * ca)).r;
  float chG = centerTex.g;
  float chB = texture(uTexture, safeUv(warped - delta * ca)).b;
  vec3 col = vec3(chR, chG, chB);

  // Phosphor aperture-grille subpixel tint (balanced for crisp UI text)
  float scan = clamp(uScanlineStrength, 0.0, 1.5);
  float scanWave = 0.5 + 0.5 * sin(warped.y * safeSize.y * 1.85);
  col *= 1.0 - scanWave * 0.13 * scan;

  float triad = mod(pos.x, 3.0);
  vec3 phosphor = mix(vec3(1.03, 0.985, 0.985), vec3(0.985, 1.03, 0.985), step(1.0, triad));
  phosphor = mix(phosphor, vec3(0.985, 0.985, 1.03), step(2.0, triad));
  col *= mix(vec3(1.0), phosphor, min(scan * 0.85, 1.0));

  // Soft travelling CRT refresh bar
  float barY = fract(uTime * 0.11);
  float barGlow = exp(-pow((warped.y - barY) * 14.0, 2.0)) * 0.032 * scan;
  col += vec3(barGlow);

  // Edge vignette & tube glass reflection arc
  float vig = smoothstep(0.32, 0.98, r * 1.18);
  col *= 1.0 - vig * (0.28 + 0.12 * curv);
  float glass = exp(-pow(length((warped - vec2(0.18, 0.12)) * vec2(1.2, 2.1)), 2.0) * 6.0) * 0.045;
  col += vec3(glass * (0.6 + 0.4 * curv));

  // Single return avoids Windows sampler compilation warning (#190809)
  vec3 outCol = mix(bezelCol, clamp(col, 0.0, 1.0), mask);
  fragColor = vec4(max(outCol, vec3(0.0)), 1.0);
}
