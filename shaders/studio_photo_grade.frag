#include <flutter/runtime_effect.glsl>

// Real-time GPU color grading, vignette, and film grain fragment shader
// for BAD GYM PhotoLab & Studio FX.
uniform vec2 uSize;
uniform float uExposure;     // -1.0 .. 1.0 (default 0.0)
uniform float uContrast;     //  0.2 .. 2.2 (default 1.0)
uniform float uSaturation;   //  0.0 .. 2.2 (default 1.0)
uniform float uTemperature;  // -1.0 .. 1.0 (default 0.0)
uniform float uVignette;     //  0.0 .. 1.0 (default 0.0)
uniform float uGrain;        //  0.0 .. 0.3 (default 0.0)
uniform sampler2D uTexture;

out vec4 fragColor;

float hash12(vec2 p) {
  vec3 p3 = fract(vec3(p.xyx) * 0.1031);
  p3 += dot(p3, p3.yzx + 33.33);
  return fract((p3.x + p3.y) * p3.z);
}

void main() {
  vec2 uv = clamp(FlutterFragCoord().xy / max(uSize, vec2(1.0)), 0.0, 1.0);
  vec4 tex = texture(uTexture, uv);
  vec4 outColor = vec4(0.0);

  if (tex.a > 0.001) {
    // Un-premultiply before color grading
    vec3 rgb = tex.rgb / tex.a;

    // Exposure
    rgb *= exp2(uExposure);

    // Temperature shift (warm orange vs cool cyan)
    rgb.r = clamp(rgb.r + uTemperature * 0.14, 0.0, 1.0);
    rgb.b = clamp(rgb.b - uTemperature * 0.14, 0.0, 1.0);

    // Contrast around 0.5 pivot
    rgb = clamp((rgb - 0.5) * uContrast + 0.5, 0.0, 1.0);

    // Saturation via Rec.709 luminance
    float luma = dot(rgb, vec3(0.2126, 0.7152, 0.0722));
    rgb = clamp(mix(vec3(luma), rgb, uSaturation), 0.0, 1.0);

    // Smooth radial vignette
    if (uVignette > 0.001) {
      float dist = length(uv - vec2(0.5)) * 1.4142;
      float vig = 1.0 - smoothstep(0.45, 1.15, dist) * uVignette * 0.78;
      rgb *= vig;
    }

    // Subtle film grain
    if (uGrain > 0.001) {
      float n = (hash12(FlutterFragCoord().xy) - 0.5) * uGrain;
      rgb = clamp(rgb + vec3(n), 0.0, 1.0);
    }

    outColor = vec4(rgb * tex.a, tex.a);
  }

  fragColor = outColor;
}
