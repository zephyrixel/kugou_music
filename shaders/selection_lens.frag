#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform float uLift;
uniform vec2 uLabelOrigin;
uniform vec2 uLabelSize;
uniform vec4 uInk;
uniform float uVisibility;
uniform vec2 uLabelPixels;
uniform sampler2D uLabels;

out vec4 fragColor;

vec4 labelTexel(vec2 center) {
  vec2 uv = center / uLabelPixels;
  if (any(lessThan(uv, vec2(0.0))) || any(greaterThan(uv, vec2(1.0)))) {
    return vec4(0.0);
  }
  return texture(uLabels, uv);
}

vec4 labelAt(vec2 p) {
  // The snapshot lives in texels, while the moving lens lives in dp.
  // Interpolate premultiplied glyph coverage even on nearest-only samplers.
  vec2 texel = (p + uLabelOrigin) * uLabelPixels / uLabelSize - 0.5;
  vec2 center = floor(texel) + 0.5;
  vec2 f = fract(texel);
  vec4 top = mix(labelTexel(center),
                 labelTexel(center + vec2(1, 0)), f.x);
  vec4 bottom = mix(labelTexel(center + vec2(0, 1)),
                    labelTexel(center + vec2(1, 1)), f.x);
  vec4 label = mix(top, bottom, f.y);
  return vec4(mix(label.rgb, uInk.rgb * label.a, uInk.a), label.a);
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

  // Bend the glyphs without reversing the sample direction near the rim.
  vec2 focus = p - offset * (0.09 * uLift)
      - normal * radius * (0.14 * edge * edge * uLift);
  vec2 disperse = normal * (0.40 * edge * edge * uLift);
  vec4 red = labelAt(focus + disperse);
  vec4 green = labelAt(focus);
  vec4 blue = labelAt(focus - disperse);
  vec4 spectral = vec4(red.r, green.g, blue.b, max(red.a, max(green.a, blue.a)));
  fragColor = mix(green, spectral, 0.35) * uVisibility;
}
