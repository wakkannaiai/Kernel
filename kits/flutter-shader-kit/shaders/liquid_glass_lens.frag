#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

// 0,1: uSize | 2,3: uPointer | 4: uLensRadius | 5: uRefraction | 6: uDispersion | 7: uDark
uniform vec2 uSize;
uniform vec2 uPointer;
uniform float uLensRadius;
uniform float uRefraction;
uniform float uDispersion;
uniform float uDark;
uniform sampler2D uTexture;

out vec4 fragColor;

vec2 clampUv(vec2 uv) {
  return clamp(uv, vec2(0.001), vec2(0.999));
}

void main() {
  vec2 pos = FlutterFragCoord().xy;
  vec2 safeSize = max(uSize, vec2(1.0));
  vec2 uv = pos / safeSize;

  float radius = max(uLensRadius, 12.0);
  vec2 delta = pos - uPointer;
  float dist = length(delta);

  vec4 orig = texture(uTexture, clampUv(uv));
  vec4 result = orig;

  if (dist <= radius + 2.0) {
    float mask = 1.0 - smoothstep(radius - 1.2, radius + 1.0, dist);
    vec2 dir = dist > 0.0001 ? delta / dist : vec2(0.0);
    float rn = clamp(dist / radius, 0.0, 1.0);

    float z = sqrt(max(1.0 - rn * rn, 0.0));
    vec3 normal = normalize(vec3(dir * rn, z + 0.35));
    float edgeBend = pow(rn, 2.2) * uRefraction;
    float magnify = (1.0 - rn * rn) * uRefraction * 0.45;
    vec2 baseOffset = -dir * (edgeBend + magnify) * radius / safeSize;

    vec2 dispStep = dir * uDispersion * pow(rn, 1.6) * radius / safeSize;
    float rCh = texture(uTexture, clampUv(uv + baseOffset + dispStep)).r;
    float gCh = texture(uTexture, clampUv(uv + baseOffset)).g;
    float bCh = texture(uTexture, clampUv(uv + baseOffset - dispStep)).b;
    float aCh = texture(uTexture, clampUv(uv + baseOffset)).a;
    vec3 refracted = vec3(rCh, gCh, bCh);

    float isDark = step(0.5, uDark);
    float fresnel = pow(rn, 3.2);
    vec3 tint = mix(vec3(0.95, 0.98, 1.0), vec3(0.70, 0.88, 1.0), isDark);
    refracted = mix(refracted, refracted * mix(vec3(0.98, 0.99, 1.0), vec3(1.06, 1.10, 1.16), isDark), 0.35);
    refracted += tint * fresnel * mix(0.24, 0.38, isDark);

    vec3 lightDir = normalize(vec3(-0.48, -0.58, 0.65));
    float spec = pow(max(dot(normal, lightDir), 0.0), 28.0);
    float rimRing = (1.0 - smoothstep(0.0, 2.2, abs(dist - radius + 1.0)));
    refracted += vec3(1.0) * (spec * mix(0.45, 0.55, isDark) + rimRing * mix(0.65, 0.72, isDark));
    refracted = clamp(refracted, 0.0, 1.0);

    vec4 lensCol = vec4(refracted, max(aCh, 0.02));
    vec3 mixedRgb = mix(orig.rgb, lensCol.rgb * lensCol.a + orig.rgb * (1.0 - lensCol.a), mask);
    float mixedA = mix(orig.a, max(orig.a, lensCol.a), mask);
    result = vec4(mixedRgb, mixedA);
  }

  fragColor = result;
}
