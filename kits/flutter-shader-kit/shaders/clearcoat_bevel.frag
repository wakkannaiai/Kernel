#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

// 0,1: uSize | 2,3: uPointer | 4: uDark | 5: uCornerRadius | 6: uBevelWidth
// 7..9: uBaseRgb | 10,11: uInteraction (x=hover, y=press) | 12: uDisabled | 13..15: uAccentRgb
uniform vec2 uSize;
uniform vec2 uPointer;
uniform float uDark;
uniform float uCornerRadius;
uniform float uBevelWidth;
uniform vec3 uBaseRgb;
uniform vec2 uInteraction;
uniform float uDisabled;
uniform vec3 uAccentRgb;

out vec4 fragColor;

float sdRoundedBox(vec2 p, vec2 b, float r) {
  vec2 q = abs(p) - b + vec2(r);
  return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r;
}

float heightAt(vec2 pos, vec2 halfBox, float r, float bevelW) {
  float d = sdRoundedBox(pos, halfBox, r);
  float t = clamp(-d / max(bevelW, 1.0), 0.0, 1.0);
  // Smooth circular quarter-profile bevel
  return sqrt(max(1.0 - (1.0 - t) * (1.0 - t), 0.0)) * bevelW * 0.72;
}

void main() {
  vec2 pos = FlutterFragCoord().xy;
  vec2 safeSize = max(uSize, vec2(1.0));
  vec2 centered = pos - safeSize * 0.5;
  vec2 halfBox = safeSize * 0.5 - vec2(0.5);
  float r = max(min(uCornerRadius, min(safeSize.x, safeSize.y) * 0.5 - 1.0), 0.0);

  float d = sdRoundedBox(centered, halfBox, r);
  float alpha = 1.0 - smoothstep(-0.5, 0.75, d);
  if (alpha <= 0.001) {
    fragColor = vec4(0.0);
    return;
  }

  float bw = max(uBevelWidth, 4.0);
  float eps = 1.5;
  float hL = heightAt(centered - vec2(eps, 0.0), halfBox, r, bw);
  float hR = heightAt(centered + vec2(eps, 0.0), halfBox, r, bw);
  float hD = heightAt(centered - vec2(0.0, eps), halfBox, r, bw);
  float hU = heightAt(centered + vec2(0.0, eps), halfBox, r, bw);
  vec3 normal = normalize(vec3(hL - hR, hD - hU, 2.0 * eps));

  vec3 lightPos = vec3(uPointer - safeSize * 0.5, 130.0);
  vec3 lightDir = normalize(lightPos - vec3(centered, 0.0));
  vec3 viewDir = vec3(0.0, 0.0, 1.0);
  vec3 halfVec = normalize(lightDir + viewDir);

  // Overhead studio key light + interactive clearcoat pointer reflection
  vec3 studioDir = normalize(vec3(-0.35, -0.75, 0.8));
  vec3 studioHalf = normalize(studioDir + viewDir);

  float diffuse = max(dot(normal, studioDir), 0.0) * 0.45 + max(dot(normal, lightDir), 0.0) * 0.55;
  float clearcoatPtr = pow(max(dot(normal, halfVec), 0.0), 58.0);
  float clearcoatStudio = pow(max(dot(normal, studioHalf), 0.0), 42.0);
  float fresnel = pow(1.0 - max(dot(normal, viewDir), 0.0), 3.0);
  float bevelMask = 1.0 - smoothstep(-bw * 1.15, -bw * 0.1, d);
  float rimSheen = 1.0 - smoothstep(0.0, bw * 0.85, max(-d, 0.0));

  float isDark = step(0.5, uDark);
  float hover = clamp(uInteraction.x, 0.0, 1.0);
  float press = clamp(uInteraction.y, 0.0, 1.0);
  float disabled = clamp(uDisabled, 0.0, 1.0);
  float activeSpec = 1.0 - disabled * 0.78;

  vec3 base = uBaseRgb + vec3(hover * 0.035 - press * 0.045);
  vec3 col = clamp(base, 0.0, 1.0) * (0.86 + 0.22 * diffuse * activeSpec);
  // Keep clearcoat gloss focused along bevels & tight specular highlight so center labels stay sharp
  float specMask = mix(0.28, 1.0, rimSheen) * bevelMask + (1.0 - bevelMask) * 0.32;
  float hoverBoost = 1.0 + hover * 0.28 - press * 0.20;
  col += vec3(1.0) * clearcoatPtr * mix(0.46, 0.34, isDark) * specMask * activeSpec * hoverBoost;
  col += vec3(1.0) * clearcoatStudio * mix(0.30, 0.22, isDark) * rimSheen * activeSpec;
  col += mix(uAccentRgb, vec3(1.0), 0.35) * fresnel * (0.30 + hover * 0.16) * activeSpec;

  float rim = 1.0 - smoothstep(0.0, 1.3, abs(d));
  vec3 baseRim = mix(uBaseRgb * 0.84, uBaseRgb * 1.28 + vec3(0.06), isDark);
  vec3 rimTint = mix(baseRim, uAccentRgb, hover * 0.45 * activeSpec);
  col = mix(col, rimTint, rim * mix(0.52, 0.62, isDark));
  float luma = dot(col, vec3(0.299, 0.587, 0.114));
  col = mix(col, vec3(luma), disabled * 0.55);
  col = clamp(col, 0.0, 1.0);

  fragColor = vec4(col * alpha, alpha);
}
