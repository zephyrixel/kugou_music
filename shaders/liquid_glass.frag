#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform float uBend;
uniform float uCornerRadius;
uniform sampler2D uBackdrop;

out vec4 fragColor;

vec4 readBackdrop(vec2 p) {
  vec2 uv = clamp(p / uSize, vec2(0.0), vec2(1.0));
#ifdef IMPELLER_TARGET_OPENGLES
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
  float spread = clamp(r * 0.09, 1.25, 4.0);
  vec2 dx = vec2(spread, 0.0);
  vec2 dy = vec2(0.0, spread);
  // A small low-pass kernel preserves backdrop color without obscuring motion.
  fragColor = readBackdrop(q) * 0.28 +
      (readBackdrop(q + dx) + readBackdrop(q - dx) +
       readBackdrop(q + dy) + readBackdrop(q - dy)) * 0.18;
}
