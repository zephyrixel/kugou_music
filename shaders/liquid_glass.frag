#include <flutter/runtime_effect.glsl>

uniform vec2 uInputSize;
uniform vec2 uViewSize;
uniform vec2 uShapeSize;
uniform vec4 uViewToShape;
uniform vec2 uShapeOffset;
uniform vec4 uShapeToView;
uniform float uCornerRadius;
uniform float uBend;
uniform float uRim;
uniform float uStrength;
uniform float uBodyFrostRadius;
uniform sampler2D uBackdrop;

out vec4 fragColor;

vec4 readBackdrop(vec2 p) {
  vec2 uv = clamp(p / uInputSize, vec2(0.0), vec2(1.0));
#if defined(IMPELLER_TARGET_OPENGLES) && !defined(IMPELLER_OPENGLES_UNFLIPPED_DEPRECATED)
  uv.y = 1.0 - uv.y;
#endif
  return texture(uBackdrop, uv);
}

// Integrate overlapping source texels instead of sampling separate points.
// This stays continuous even with Impeller's nearest ImageFilter sampler.
// At half a texel it is ordinary bilinear reconstruction. The cap gives at
// most five texels per axis, with only 2×2 at the clear boundary.
vec4 sampleGlass(vec2 q, float radius) {
  vec2 lo = q - radius;
  vec2 hi = q + radius;
  vec2 start = floor(lo);
  vec2 end = ceil(hi);
  vec4 sum = vec4(0.0);
  for (int j = 0; j < 5; ++j) {
    float y = start.y + float(j);
    if (y >= end.y) break;
    float wy = min(y + 1.0, hi.y) - max(y, lo.y);
    for (int i = 0; i < 5; ++i) {
      float x = start.x + float(i);
      if (x >= end.x) break;
      float wx = min(x + 1.0, hi.x) - max(x, lo.x);
      sum += readBackdrop(vec2(x + 0.5, y + 0.5)) * (wx * wy);
    }
  }
  return sum / (4.0 * radius * radius);
}

void main() {
  vec2 p = FlutterFragCoord().xy;
  vec2 q = p;
  vec2 n = vec2(0);
  float edge = 0.0;
  // Don't invent the origin of a cropped/intermediate backdrop.
  if (all(lessThan(abs(uInputSize - uViewSize), vec2(0.5)))) {
    vec2 local = vec2(dot(uViewToShape.xy, p), dot(uViewToShape.zw, p))
        + uShapeOffset;
    vec2 halfSize = uShapeSize * 0.5;
    float r = min(uCornerRadius, min(halfSize.x, halfSize.y));
    vec2 offset = local - halfSize;
    vec2 corner = abs(offset) - (halfSize - r);
    vec2 outside = max(corner, 0.0);
    float cornerLength = length(outside);
    float distanceToEdge = cornerLength + min(max(corner.x, corner.y), 0.0) - r;
    n = sign(offset) * (cornerLength > 0.0001
        ? outside / cornerLength
        : (corner.x > corner.y ? vec2(1, 0) : vec2(0, 1)));
    float width = min(8.0, min(halfSize.x, halfSize.y) * 0.34);
    // A point that does not line up with the clip cannot carry edge optics.
    // The small tolerance covers rounded clip antialiasing at a swiped edge.
    if (distanceToEdge <= 1.0) {
      edge = 1.0 - smoothstep(0.0, max(width, 0.01), -distanceToEdge);
    }
    // A <= width / 2 leaves >= 1/4 slope in the normal direction.
    vec2 bend = n * (width * min(uBend, 0.5) * edge);
    q -= vec2(dot(uShapeToView.xy, bend), dot(uShapeToView.zw, bend));
  }
  // Reconstruct the background once and keep the rim clearer than the
  // body. Lighting afterward keeps the rim from being blurred with the image.
  vec4 glass;
  if (uBodyFrostRadius >= 0.0) {
    float viewScale = length(uShapeToView.xz);
    float bodyRadius = clamp(uBodyFrostRadius * viewScale, 0.5, 1.97);
    glass = sampleGlass(q, mix(bodyRadius, 0.5, edge));
  } else {
    glass = readBackdrop(q);
  }
  float border = smoothstep(0.64, 0.96, edge);
  float light = dot(n, normalize(vec2(-0.70, -0.65)));
  vec3 lifted = glass.rgb + (vec3(glass.a) - glass.rgb)
      * (border * uRim * max(light, 0.0));
  lifted *= 1.0 - (border * uRim * max(-light, 0.0) * 0.44);
  fragColor = vec4(lifted, glass.a) * uStrength;
}
