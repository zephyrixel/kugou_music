#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform float uBend;
uniform float uCornerRadius;
uniform float uFrost;
uniform float uRim;
uniform float uStrength;
uniform sampler2D uBackdrop;

out vec4 fragColor;

vec4 readBackdrop(vec2 p) {
  vec2 uv = clamp(p / uSize, vec2(0.0), vec2(1.0));
// Flutter 3.47+ already stores GLES render targets top-down.
#if defined(IMPELLER_TARGET_OPENGLES) && !defined(IMPELLER_OPENGLES_UNFLIPPED_DEPRECATED)
  uv.y = 1.0 - uv.y;
#endif
  return texture(uBackdrop, uv);
}

void main() {
  vec2 p = FlutterFragCoord().xy;
  vec2 center = uSize * 0.5;
  float r = min(uCornerRadius, min(center.x, center.y));
  vec2 offset = p - center;
  vec2 normal = sign(offset) * max(abs(offset) - (center - r), 0.0);
  float d = length(normal);
  float edge = smoothstep(max(0.0, r - max(r * 0.35, 2.0)), r, d);
  vec2 n = normal / max(d, 1.0);
  vec2 q = p - n * (uBend * r * edge * edge);
  // The face frosts more than the rim, so the actual bend remains legible.
  float spread = max(0.8, uFrost * (1.0 - 0.53 * edge));
  vec2 dx = vec2(spread, 0.0);
  vec2 dy = vec2(0.0, spread);
  vec4 glass = readBackdrop(q) * 0.28 +
      (readBackdrop(q + dx) + readBackdrop(q - dx) +
       readBackdrop(q + dy) + readBackdrop(q - dy)) * 0.18;
  // Directional rim responds to the sampled luminance instead of drawing a
  // fixed white edge. No chromatic split without a measured use case.
  float border = smoothstep(0.64, 0.96, edge);
  float light = dot(n, normalize(vec2(-0.70, -0.65)));
  vec3 lifted = glass.rgb + (vec3(glass.a) - glass.rgb)
      * (border * uRim * max(light, 0.0));
  lifted *= 1.0 - (border * uRim * max(-light, 0.0) * 0.44);
  // Fade the premultiplied output over the real backdrop. Mixing with a
  // second texture sample here can resample sharp icons even near zero.
  fragColor = vec4(lifted, glass.a) * uStrength;
}
