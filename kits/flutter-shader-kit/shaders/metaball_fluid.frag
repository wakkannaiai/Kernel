#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

// 0,1: uSize | 2: uProgress (0..1) | 3: uDark | 4..6: uAccent
uniform vec2 uSize;
uniform float uProgress;
uniform float uDark;
uniform vec3 uAccent;

out vec4 fragColor;

float smin(float a, float b, float k) {
  float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
  return mix(b, a, h) - k * h * (1.0 - h);
}

float sdCircle(vec2 p, float r) {
  return length(p) - r;
}

void main() {
  vec2 pos = FlutterFragCoord().xy;
  vec2 safeSize = max(uSize, vec2(1.0));
  float h = safeSize.y;
  float cy = h * 0.5;
  float t = clamp(uProgress, 0.0, 1.0);
  float isDark = step(0.5, uDark);

  // Outer pill track
  float trackRadius = h * 0.44;
  float leftX = h * 0.5;
  float rightX = safeSize.x - h * 0.5;
  vec2 trackSeg = vec2(clamp(pos.x, leftX, rightX), cy);
  float trackDist = length(pos - trackSeg) - trackRadius;
  float trackMask = 1.0 - smoothstep(-0.6, 0.8, trackDist);

  vec3 trackBg = mix(
    mix(vec3(0.88), uAccent * 0.25 + vec3(0.75), t),
    mix(vec3(0.16), uAccent * 0.26 + vec3(0.10), t),
    isDark
  );
  vec3 trackRimCol = mix(vec3(0.76), vec3(0.34), isDark);
  float trackRim = 1.0 - smoothstep(0.0, 1.3, abs(trackDist));
  vec3 col = mix(trackBg, trackRimCol, trackRim * 0.55);

  // Metaball smooth-min gooey thumb + lagging anchor droplet + stretched tail
  float pad = h * 0.5;
  float travel = max(safeSize.x - pad * 2.0, 1.0);
  float leadX = pad + travel * smoothstep(0.0, 0.82, t);
  float trailX = pad + travel * smoothstep(0.18, 1.0, t);
  float midX = (leadX + trailX) * 0.5;
  float stretch = sin(t * 3.14159);

  float rMain = h * (0.31 - 0.03 * stretch);
  float rTrail = h * (0.21 + 0.04 * (1.0 - stretch));
  float rAnchor = h * 0.14 * (0.35 + 0.65 * stretch);

  float d1 = sdCircle(pos - vec2(leadX, cy), rMain);
  float d2 = sdCircle(pos - vec2(trailX, cy), rTrail);
  float d3 = sdCircle(pos - vec2(midX, cy), rAnchor);
  float blobDist = smin(smin(d1, d2, h * 0.26), d3, h * 0.22);

  float blobMask = 1.0 - smoothstep(-0.7, 0.7, blobDist);
  float blobInner = clamp(-blobDist / max(rMain, 1.0), 0.0, 1.0);

  vec3 inactiveBlob = mix(vec3(0.99), vec3(0.74), isDark);
  vec3 activeBlob = mix(uAccent, mix(uAccent, vec3(1.0), 0.3), isDark);
  vec3 blobCol = mix(inactiveBlob, activeBlob, t);

  // Soft dome highlight inside liquid metaball
  vec2 glossCenter = vec2(mix(trailX, leadX, 0.65) - h * 0.07, cy - h * 0.10);
  float gloss = exp(-length(pos - glossCenter) / max(h * 0.20, 4.0));
  blobCol += vec3(1.0) * (gloss * 0.48 + (1.0 - blobInner) * 0.12);
  blobCol = clamp(blobCol, 0.0, 1.0);

  // Soft drop shadow beneath blob inside track
  float shadowDist = sdCircle(pos - vec2((leadX + trailX) * 0.5, cy + 2.0), rMain * 0.96);
  float shadow = (1.0 - smoothstep(-1.0, 6.5, shadowDist)) * 0.28 * trackMask;
  col *= (1.0 - shadow * (1.0 - blobMask));

  col = mix(col, blobCol, blobMask);
  float outAlpha = clamp(max(trackMask, blobMask), 0.0, 1.0);

  fragColor = vec4(col * outAlpha, outAlpha);
}
