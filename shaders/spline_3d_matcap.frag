#include <flutter/runtime_effect.glsl>

// Real-time raymarched 3D MatCap, Fresnel rim lighting & volumetric fog
// fragment shader for BAD GYM Spline 3D GPU Lab.
uniform vec2 uSize;
uniform float uPitch;       // radians
uniform float uYaw;         // radians
uniform float uShapeKind;   // 0=Sphere, 1=Torus, 2=RoundedBox
uniform float uMatcapMode;  // 0=Clay, 1=Chrome, 2=Obsidian, 3=Emerald, 4=Holo
uniform float uFresnel;     // 0.0 .. 1.0
uniform float uFog;         // 0.0 .. 1.0
uniform vec3 uPrimaryColor;
uniform vec3 uAccentColor;

out vec4 fragColor;

mat3 rotX(float a) {
  float c = cos(a), s = sin(a);
  return mat3(1.0, 0.0, 0.0, 0.0, c, -s, 0.0, s, c);
}

mat3 rotY(float a) {
  float c = cos(a), s = sin(a);
  return mat3(c, 0.0, s, 0.0, 1.0, 0.0, -s, 0.0, c);
}

float sdTorus(vec3 p, vec2 t) {
  vec2 q = vec2(length(p.xz) - t.x, p.y);
  return length(q) - t.y;
}

float sdRoundBox(vec3 p, vec3 b, float r) {
  vec3 q = abs(p) - b;
  return length(max(q, 0.0)) + min(max(q.x, max(q.y, q.z)), 0.0) - r;
}

float mapScene(vec3 p) {
  vec3 q = rotX(uPitch) * rotY(uYaw) * p;
  if (uShapeKind < 0.5) {
    return length(q) - 0.62;
  } else if (uShapeKind < 1.5) {
    return sdTorus(q, vec2(0.46, 0.19));
  }
  return sdRoundBox(q, vec3(0.44, 0.44, 0.44), 0.10);
}

vec3 calcNormal(vec3 p) {
  vec2 e = vec2(0.0025, -0.0025);
  return normalize(
    e.xyy * mapScene(p + e.xyy) +
    e.yyx * mapScene(p + e.yyx) +
    e.yxy * mapScene(p + e.yxy) +
    e.xxx * mapScene(p + e.xxx)
  );
}

void main() {
  vec2 res = max(uSize, vec2(1.0));
  vec2 uv = (FlutterFragCoord().xy * 2.0 - res) / min(res.x, res.y);

  vec3 ro = vec3(0.0, 0.0, 2.2);
  vec3 rd = normalize(vec3(uv, -1.65));

  vec3 bg = mix(
    vec3(0.03, 0.05, 0.11),
    uPrimaryColor * 0.24 + uAccentColor * 0.14,
    clamp(0.65 - length(uv) * 0.48, 0.0, 1.0)
  );

  float t = 0.0;
  float hit = -1.0;
  for (int i = 0; i < 40; i++) {
    vec3 p = ro + rd * t;
    float d = mapScene(p);
    if (d < 0.002) {
      hit = t;
      break;
    }
    if (t > 4.2) break;
    t += d;
  }

  vec3 col = bg;
  if (hit > 0.0) {
    vec3 p = ro + rd * hit;
    vec3 n = calcNormal(p);
    vec3 lightDir = normalize(vec3(0.65, 0.78, 0.82));
    vec3 halfVec = normalize(lightDir - rd);

    float diff = max(dot(n, lightDir), 0.0);
    float specPow = (uMatcapMode > 0.5 && uMatcapMode < 1.5) ? 64.0 : 28.0;
    float spec = pow(max(dot(n, halfVec), 0.0001), specPow);
    float fresnel = pow(max(1.0 - max(dot(n, -rd), 0.0), 0.0001), 2.8) * uFresnel;

    vec3 baseCol = uPrimaryColor;
    if (uMatcapMode > 0.5 && uMatcapMode < 1.5) {
      // Chrome silver reflective bands
      float band = 0.5 + 0.5 * sin(n.y * 5.0 + n.x * 2.5);
      baseCol = mix(vec3(0.28, 0.34, 0.45), vec3(0.92, 0.96, 1.0), band);
    } else if (uMatcapMode > 1.5 && uMatcapMode < 2.5) {
      // Obsidian dark gloss
      baseCol = vec3(0.06, 0.08, 0.14);
    } else if (uMatcapMode > 2.5 && uMatcapMode < 3.5) {
      // Emerald quartz
      baseCol = mix(vec3(0.02, 0.36, 0.24), vec3(0.22, 0.92, 0.60), diff);
    } else if (uMatcapMode > 3.5) {
      // Holo iridescent prism
      baseCol = 0.5 + 0.5 * cos(vec3(0.0, 2.1, 4.2) + n.xyx * 3.1 + uYaw);
    }

    col = baseCol * (0.24 + 0.82 * diff)
        + uAccentColor * (spec * 0.88 + fresnel * 0.95);

    float fogAmt = smoothstep(1.2, 3.6, hit) * uFog * 0.65;
    col = mix(col, bg, fogAmt);
  } else {
    float glow = exp(-length(uv) * 2.4) * uFresnel * 0.35;
    col += uAccentColor * glow;
  }

  fragColor = vec4(clamp(col, 0.0, 1.0), 1.0);
}
