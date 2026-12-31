#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

// Anime Cel-Shaded Surface (赛璐璐硬边二分/三分光影 + 交界线色相偏移).
// 0,1: uSize | 2,3: uPointer | 4,5,6: uBaseRgb | 7,8,9: uTerminatorRgb
// 10,11,12: uShadowRgb | 13: uHalftone
uniform vec2 uSize;
uniform vec2 uPointer;
uniform vec3 uBaseRgb;
uniform vec3 uTerminatorRgb;
uniform vec3 uShadowRgb;
uniform float uHalftone;

out vec4 fragColor;

float sdRoundedBox(vec2 p, vec2 b, float r) {
  vec2 q = abs(p) - b + vec2(r);
  return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r;
}

void main() {
  vec2 pos = FlutterFragCoord().xy;
  vec2 safeSize = max(uSize, vec2(1.0));
  vec2 uv = pos / safeSize;

  float r = min(10.0, min(safeSize.x, safeSize.y) * 0.22);
  float d = sdRoundedBox(pos - safeSize * 0.5, safeSize * 0.5 - vec2(1.0), r);
  float mask = 1.0 - smoothstep(-0.4, 0.85, d);

  // Stylized light direction steered by pointer, lifted slightly so top-right card metrics stay crisp.
  vec2 ptrUv = clamp(uPointer / safeSize, vec2(0.0), vec2(1.0));
  float lightField = dot(uv - vec2(0.5), normalize(vec2(-0.72, -0.58))) +
                     dot(ptrUv - vec2(0.5), vec2(-0.28, -0.22)) + 0.46;

  // Hard stepped 3-band anime cel ramp (Base / 1st Shade / 2nd Shade)
  float band1 = smoothstep(0.24, 0.265, lightField);
  float band2 = smoothstep(-0.08, -0.055, lightField);

  vec3 shade2 = mix(uShadowRgb, uBaseRgb, 0.52);
  vec3 shade1 = mix(uShadowRgb, uBaseRgb, 0.78);
  vec3 col = mix(shade2, shade1, band2);
  col = mix(col, uBaseRgb, band1);

  // Signature Guilty Gear / Genshin high-saturation terminator hue-shift strip
  float terminator = exp(-pow((lightField - 0.25) * 26.0, 2.0));
  col = mix(col, uTerminatorRgb, terminator * 0.52);

  // Hard-cut geometric anime diagonal specular ribbon
  float ribbonPos = uv.x * 0.82 + uv.y * 0.36 - (ptrUv.x * 0.28 + 0.24);
  float specA = (1.0 - smoothstep(0.022, 0.032, abs(ribbonPos))) * band1;
  float specB = (1.0 - smoothstep(0.008, 0.014, abs(ribbonPos - 0.075))) * band1;
  col = mix(col, mix(uBaseRgb, vec3(1.0), 0.72), clamp(specA * 0.45 + specB * 0.35, 0.0, 1.0));

  // Optional screen-tone halftone dots confined strictly to shadow zone
  vec2 rot = mat2(0.866, -0.5, 0.5, 0.866) * pos;
  vec2 cell = fract(rot / 7.5) - 0.5;
  float dotMask = (1.0 - smoothstep(0.16, 0.24, length(cell))) * (1.0 - band1);
  col = mix(col, uShadowRgb * 0.86, dotMask * clamp(uHalftone, 0.0, 1.0) * 0.30);

  // Colored crisp outer ink line (darker hue-shifted derivative, never dead black)
  vec3 inkCol = mix(uShadowRgb, uTerminatorRgb, 0.28) * 0.72;
  float outline = 1.0 - smoothstep(0.0, 1.85, abs(d + 0.7));
  col = mix(col, inkCol, outline);
  col = clamp(col, 0.0, 1.0);

  fragColor = vec4(max(col, vec3(0.0)) * mask, mask);
}
