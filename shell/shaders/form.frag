#version 440
// A bar with a form of its own (Formed.qml): pieces instead of one frame or island, with the drawers as in liquid.frag.
// Rebuild after a change: /usr/lib/qt6/bin/qsb --qt6 -o form.frag.qsb form.frag
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
  mat4 qt_Matrix;
  float qt_Opacity;
  float soft; float round_; float shade;
  vec4 color; vec4 area; vec4 hole;      // these and d0 to d7 as in liquid.frag
  vec4 d0; vec4 d1; vec4 d2; vec4 d3; vec4 d4; vec4 d5; vec4 d6; vec4 d7;
  vec4 p0; vec4 p1; vec4 p2; vec4 p3; vec4 p4; vec4 p5;      // pieces: left, top, right, bottom
  vec4 s0; vec4 s1; vec4 s2; vec4 s3; vec4 s4; vec4 s5;      // corner radius, corner (0 round, 1 cut, 2 scooped), 1 = cuts away, slant
  vec4 c0; vec4 c1; vec4 c2; vec4 c3; vec4 c4; vec4 c5;      // colour where it begins
  vec4 e0; vec4 e1; vec4 e2; vec4 e3; vec4 e4; vec4 e5;      // and where it ends
  vec4 line; vec4 glow;                  // outline, and the shadow's colour
  vec4 trim;                             // outline width, shadow reach, how round pieces melt together, 1 = the bar stands upright
  vec4 wall;                             // a line at the edge of the screen the pieces flare out to: normal x, y, offset, 1 = on
  vec4 lamp; vec4 beam;                  // the glow, as in liquid.frag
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

vec2 way(vec2 p, vec4 r, float rad) {
  vec2 h = (r.zw - r.xy) * 0.5, o = p - r.xy - h, q = abs(o) - h, s = vec2(o.x < 0.0 ? -1.0 : 1.0, o.y < 0.0 ? -1.0 : 1.0);
  q += min(rad, min(h.x, h.y));
  return q.x > 0.0 && q.y > 0.0 ? normalize(q) * s : q.x > q.y ? vec2(s.x, 0.0) : vec2(0.0, s.y);
}
void grow(inout float d, inout vec2 g, inout vec4 col, vec2 p, vec4 r) {
  if (none(r)) return;
  float e = slab(p, r, round_), k;
  vec2 n = way(p, r, round_);
  col = mix(col, color, smoothstep(-3.0, 3.0, d - e));
  k = soft * (1.0 - clamp(dot(g, n), 0.0, 1.0));
  float m = max(k, min(d, e)) - length(max(vec2(k - d, k - e), 0.0));
  vec2 mid = mix(g, n, smoothstep(-soft, soft, d - e));
  g = dot(mid, mid) > 0.0001 ? normalize(mid) : n;
  d = m;
}
void add(inout float d, inout vec4 col, vec2 p, vec4 r) {
  if (none(r)) return;
  float e = slab(p, r, round_);
  col = mix(col, color, smoothstep(-3.0, 3.0, d - e));
  d = melt(d, e, soft);
}

void main() {
  vec2 p = qt_TexCoord0 * area.xy;
  bool pod = area.w > 0.0;
  float d = pod ? 10000.0 : -slab(p, hole, round_);
  vec4 col = color;
  put(d, col, p, p0, s0, c0, e0); put(d, col, p, p1, s1, c1, e1); put(d, col, p, p2, s2, c2, e2);
  put(d, col, p, p3, s3, c3, e3); put(d, col, p, p4, s4, c4, e4); put(d, col, p, p5, s5, c5, e5);
  bite(d, p, p0, s0); bite(d, p, p1, s1); bite(d, p, p2, s2); bite(d, p, p3, s3); bite(d, p, p4, s4); bite(d, p, p5, s5);
  if (wall.w > 0.5 && d < soft) d = min(d, melt(d, dot(p, wall.xy) + wall.z, soft));
  if (pod) {
    vec2 g = way(p, hole, area.w);
    grow(d, g, col, p, d0); grow(d, g, col, p, d1); grow(d, g, col, p, d2); grow(d, g, col, p, d3);
    grow(d, g, col, p, d4); grow(d, g, col, p, d5); grow(d, g, col, p, d6); grow(d, g, col, p, d7);
  } else {
    add(d, col, p, d0); add(d, col, p, d1); add(d, col, p, d2); add(d, col, p, d3);
    add(d, col, p, d4); add(d, col, p, d5); add(d, col, p, d6); add(d, col, p, d7);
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
