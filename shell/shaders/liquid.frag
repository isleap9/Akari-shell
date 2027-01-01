#version 440
// The bar and its drawers as one liquid surface (Liquid.qml): the frame with its bulges, the island, or the pieces of a form.
// Every shape is a distance field, and `melt` rounds the places where two of them meet.
// Rebuild after a change: /usr/lib/qt6/bin/qsb --qt6 -o liquid.frag.qsb liquid.frag
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
  mat4 qt_Matrix;
  float qt_Opacity;
  float soft;      // radius of the melted joints
  float round_;    // corner radius
  float shade;     // strength of the shadow
  vec4 color;
  vec4 area;       // width and height of the window, the corner radius of the frame's opening
  vec4 hole;       // the frame's opening: left, top, right, bottom
  vec4 d0; vec4 d1; vec4 d2; vec4 d3; vec4 d4; vec4 d5; vec4 d6; vec4 d7; vec4 d8; vec4 d9;      // drawers, the same way
  vec4 g0; vec4 g1; vec4 g2;             // the frame's bulges, the same way
  vec4 bulge;                            // their corner radius, how round they join the frame, what floats (1 = the bulges, 2 = the form), 1 = bulges on
  vec4 l0; vec4 l1; vec2 l2;                     // which drawers belong to what floats
  vec4 p0; vec4 p1; vec4 p2; vec4 p3; vec4 p4; vec4 p5;      // pieces: left, top, right, bottom
  vec4 s0; vec4 s1; vec4 s2; vec4 s3; vec4 s4; vec4 s5;      // corner radius, corner (0 round, 1 cut, 2 scooped), 1 = cuts away, slant
  vec4 c0; vec4 c1; vec4 c2; vec4 c3; vec4 c4; vec4 c5;      // colour where it begins
  vec4 e0; vec4 e1; vec4 e2; vec4 e3; vec4 e4; vec4 e5;      // and where it ends
  vec4 line; vec4 glow;                  // outline, and the shadow's colour
  vec4 trim;                             // outline width, shadow reach, how round pieces melt together, 1 = the bar stands upright
  vec4 lamp;                             // the glow's colour and strength
  vec4 beam;                             // distance from the frame's bar: normal x, y, offset (0 = everywhere), and how far the glow reaches
};

float slab(vec2 p, vec4 r, float rad) {
  vec2 h = (r.zw - r.xy) * 0.5, q = abs(p - r.xy - h) - h;
  float c = min(rad, min(h.x, h.y));
  q += c;
  return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - c;
}
float piece(vec2 p, vec4 r, vec4 s) {
  vec2 h = (r.zw - r.xy) * 0.5, o = p - r.xy - h;
  float tilt = 1.0;
  if (s.w != 0.0) {
    if (trim.w > 0.5) { o.y += s.w * o.x / h.x; tilt = h.x / length(vec2(h.x, s.w)); }
    else { o.x += s.w * o.y / h.y; tilt = h.y / length(vec2(h.y, s.w)); }
  }
  vec2 q = abs(o) - h;
  float c = min(s.x, min(h.x, h.y));
  if (s.y < 0.5) { q += c; return (length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - c) * tilt; }
  float box = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0);
  return max(box, s.y < 1.5 ? (q.x + q.y + c) * 0.7071 : c - length(q)) * tilt;
}
float melt(float a, float b, float k) {
  vec2 near = max(vec2(k - a, k - b), 0.0);
  return max(k, min(a, b)) - length(near);
}
bool none(vec4 r) { return r.z - r.x < 0.5 || r.w - r.y < 0.5; }
void put(inout float d, inout vec4 col, vec2 p, vec4 r, vec4 s, vec4 a, vec4 b) {
  if (none(r) || s.z > 0.5) return;
  float e = piece(p, r, s), t = clamp(trim.w > 0.5 ? (p.y - r.y) / (r.w - r.y) : (p.x - r.x) / (r.z - r.x), 0.0, 1.0);
  col = mix(col, mix(a, b, t), smoothstep(-3.0, 3.0, d - e));
  d = melt(d, e, trim.z);
}
void bite(inout float d, vec2 p, vec4 r, vec4 s) { if (!none(r) && s.z > 0.5) d = max(d, -piece(p, r, s)); }

// Which way is out of a slab.
vec2 way(vec2 p, vec4 r, float rad) {
  vec2 h = (r.zw - r.xy) * 0.5, o = p - r.xy - h, q = abs(o) - h, s = vec2(o.x < 0.0 ? -1.0 : 1.0, o.y < 0.0 ? -1.0 : 1.0);
  q += min(rad, min(h.x, h.y));
  return q.x > 0.0 && q.y > 0.0 ? normalize(q) * s : q.x > q.y ? vec2(s.x, 0.0) : vec2(0.0, s.y);
}
// Surfaces that share an edge must not swell, so only those that meet at an angle melt.
void fuse(inout float d, inout vec2 g, float e, vec2 n, float soft_) {
  float k = soft_ * (1.0 - clamp(dot(g, n), 0.0, 1.0));
  float m = max(k, min(d, e)) - length(max(vec2(k - d, k - e), 0.0));
  vec2 mid = mix(g, n, smoothstep(-soft, soft, d - e));
  g = dot(mid, mid) > 0.0001 ? normalize(mid) : n;
  d = m;
}
void grow(inout float d, inout vec2 g, inout vec4 col, vec2 p, vec4 r) {
  if (none(r)) return;
  float e = slab(p, r, round_);
  col = mix(col, color, smoothstep(-3.0, 3.0, d - e));
  fuse(d, g, e, way(p, r, round_), soft);
}
void swell(inout float d, inout vec2 g, vec2 p, vec4 r) { if (!none(r)) fuse(d, g, slab(p, r, bulge.x), way(p, r, bulge.x), soft); }
void add(inout float d, inout vec4 col, vec2 p, vec4 r) {
  if (none(r)) return;
  float e = slab(p, r, round_);
  col = mix(col, color, smoothstep(-3.0, 3.0, d - e));
  d = melt(d, e, soft);
}

void drop(inout float d, inout vec4 col, inout float e, inout vec2 n, inout vec4 tint, vec2 p, vec4 r, float own) {
  if (own > 0.5) grow(e, n, tint, p, r); else add(d, col, p, r);
}

void main() {
  vec2 p = qt_TexCoord0 * area.xy;
  // `d` is the frame with what hangs from it, `e` what floats: an island, its drawers, or the pieces of a form.
  float d = -slab(p, hole, area.z), e = 10000.0;
  vec2 g = -way(p, hole, area.z), n = vec2(0.0);
  vec4 col = color, tint = color;
  bool adrift = bulge.z > 0.5;
  if (bulge.w > 0.5) {
    swell(e, n, p, g0); swell(e, n, p, g1); swell(e, n, p, g2);
    if (!adrift) { fuse(d, g, e, n, bulge.y); e = 10000.0; }
  }
  if (bulge.z > 1.5) {
    put(e, tint, p, p0, s0, c0, e0); put(e, tint, p, p1, s1, c1, e1); put(e, tint, p, p2, s2, c2, e2);
    put(e, tint, p, p3, s3, c3, e3); put(e, tint, p, p4, s4, c4, e4); put(e, tint, p, p5, s5, c5, e5);
    bite(e, p, p0, s0); bite(e, p, p1, s1); bite(e, p, p2, s2); bite(e, p, p3, s3); bite(e, p, p4, s4); bite(e, p, p5, s5);
    if (!none(p0)) n = way(p, p0, s0.x);
  } else {
    put(d, col, p, p0, s0, c0, e0); put(d, col, p, p1, s1, c1, e1); put(d, col, p, p2, s2, c2, e2);
    put(d, col, p, p3, s3, c3, e3); put(d, col, p, p4, s4, c4, e4); put(d, col, p, p5, s5, c5, e5);
    bite(d, p, p0, s0); bite(d, p, p1, s1); bite(d, p, p2, s2); bite(d, p, p3, s3); bite(d, p, p4, s4); bite(d, p, p5, s5);
  }
  drop(d, col, e, n, tint, p, d0, l0.x); drop(d, col, e, n, tint, p, d1, l0.y); drop(d, col, e, n, tint, p, d2, l0.z); drop(d, col, e, n, tint, p, d3, l0.w);
  drop(d, col, e, n, tint, p, d4, l1.x); drop(d, col, e, n, tint, p, d5, l1.y); drop(d, col, e, n, tint, p, d6, l1.z); drop(d, col, e, n, tint, p, d7, l1.w);
  drop(d, col, e, n, tint, p, d8, l2.x); drop(d, col, e, n, tint, p, d9, l2.y);
  if (adrift) {
    col = mix(col, tint, smoothstep(-3.0, 3.0, d - e));
    fuse(d, g, e, n, bulge.y);
  }
  float w = max(fwidth(d), 0.0001);
  float body = clamp(0.5 - d / w, 0.0, 1.0);
  float edge = trim.x > 0.0 ? body * clamp(0.5 + (d + trim.x) / w, 0.0, 1.0) * line.a : 0.0;
  float dark = d < trim.y ? shade * pow(1.0 - clamp(d / trim.y, 0.0, 1.0), 2.0) * (1.0 - body) : 0.0;
  float far = 1.0 - clamp(d / beam.w, 0.0, 1.0), along = clamp((dot(p, beam.xy) + beam.z) / (beam.w * 3.0), 0.0, 1.0);
  float shine = min(0.29 - dark, lamp.a * far * far * (1.0 - along) * (1.0 - body));
  float a = col.a * body;
  vec4 o = vec4(col.rgb * a, a);
  o = o * (1.0 - edge) + vec4(line.rgb, 1.0) * edge;
  fragColor = (o + vec4(glow.rgb * dark + lamp.rgb * shine, dark + shine)) * qt_Opacity;
}
