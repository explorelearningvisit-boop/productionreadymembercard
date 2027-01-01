#include <flutter/runtime_effect.glsl>

// Lightweight single-return Impeller fragment shader for MotionSites
// luminous liquid-glass gradient hairline rims.
uniform vec2 uSize;
uniform float uRadius;
uniform float uRimWidth;
uniform vec4 uTint;
uniform vec4 uAccent;

out vec4 fragColor;

float sdRoundedBox(vec2 p, vec2 b, float r) {
  vec2 q = abs(p) - b + vec2(r);
  return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r;
}

void main() {
  vec2 res = max(uSize, vec2(1.0));
  vec2 pos = FlutterFragCoord().xy;
  vec2 halfSize = res * 0.5;
  float r = clamp(uRadius, 0.0, min(halfSize.x, halfSize.y));
  float rimW = max(uRimWidth, 0.5);

  float d = sdRoundedBox(pos - halfSize, halfSize, r);
  float insideMask = 1.0 - smoothstep(-0.75, 0.75, d);
  float rimMask = insideMask * (1.0 - smoothstep(max(0.15, rimW * 0.25), rimW + 0.75, max(-d, 0.0)));

  vec2 uv = clamp(pos / res, 0.0, 1.0);
  // Bright at top & bottom edges, fading gently along left & right vertical spans.
  float topBottomFactor = pow(abs(uv.y * 2.0 - 1.0), 1.35);
  float edgeLuminance = mix(0.20, 1.0, topBottomFactor);
  float gradientMix = smoothstep(0.0, 1.0, uv.y * 0.72 + uv.x * 0.28);

  vec4 rimColor = mix(uTint, uAccent, gradientMix);
  float alpha = clamp(rimColor.a * rimMask * edgeLuminance, 0.0, 1.0);
  fragColor = vec4(rimColor.rgb * alpha, alpha);
}
