#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform float uLift;
uniform vec2 uLabelOrigin;
uniform vec2 uLabelSize;
uniform sampler2D uLabels;

out vec4 fragColor;

vec4 labelAt(vec2 p) {
  vec2 uv = (p + uLabelOrigin) / uLabelSize;
  if (any(lessThan(uv, vec2(0.0))) || any(greaterThan(uv, vec2(1.0)))) {
    return vec4(0.0);
  }
  return texture(uLabels, uv);
}

void main() {
  vec2 center = uSize * 0.5;
  float radius = min(center.x, center.y);
  vec2 p = FlutterFragCoord().xy;
  vec2 offset = p - center;
  vec2 core = max(center - radius, 0.0);
  vec2 tip = sign(offset) * max(abs(offset) - core, 0.0);
  float distanceToEdge = length(tip);
  vec2 normal = tip / max(distanceToEdge, 1.0);
  float edge = smoothstep(radius * 0.35, radius, distanceToEdge);

  // Magnify the drawn glyphs and bend their strokes as they cross the lens.
  vec2 focus = p - offset * (0.19 * uLift)
      - normal * radius * (0.38 * edge * edge * uLift);
  vec2 disperse = normal * (0.40 * edge * edge * uLift);
  vec4 red = labelAt(focus + disperse);
  vec4 green = labelAt(focus);
  vec4 blue = labelAt(focus - disperse);
  vec4 spectral = vec4(red.r, green.g, blue.b, max(red.a, max(green.a, blue.a)));
  fragColor = mix(green, spectral, 0.35);
}
