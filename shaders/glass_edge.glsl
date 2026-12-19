// Local logical-pixel geometry, shared by backdrop and ink. A radius of
// half the short side gives the rendered stadium without axis-specific rims.
struct GlassEdge {
  float distance;
  vec2 normal;
};

GlassEdge roundedEdge(vec2 point, vec2 size, float radius) {
  vec2 halfSize = size * 0.5;
  float r = min(radius, min(halfSize.x, halfSize.y));
  vec2 centered = point - halfSize;
  vec2 q = abs(centered) - (halfSize - r);
  vec2 outside = max(q, 0.0);
  float span = length(outside);
  vec2 normal = sign(centered) * (span > 0.0001
      ? outside / span : (q.x > q.y ? vec2(1, 0) : vec2(0, 1)));
  return GlassEdge(span + min(max(q.x, q.y), 0.0) - r, normal);
}

struct CapsuleOptics {
  vec2 offset;
  float refraction;
};

// Keep the center clear and build toward the lip without reversing the
// source direction. Refraction and directional rim lighting have different
// profiles; the rounded paint clip supplies edge coverage to both layers.
CapsuleOptics capsuleOptics(GlassEdge edge, vec2 size, float lift) {
  float width = min(12.0, min(size.x, size.y) * 0.22);
  float depth = -edge.distance;
  float refraction = 1.0 - smoothstep(0.0, max(width, 0.01), depth);
  return CapsuleOptics(
      edge.normal * -(0.3125 * width * lift * refraction), refraction);
}
