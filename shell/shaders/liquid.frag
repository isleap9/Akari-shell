#version 440
// The frame, or the island, and its drawers as one liquid surface. Every shape is a distance field, and `melt` rounds the places where
// two of them meet. Rebuild after a change: /usr/lib/qt6/bin/qsb --qt6 -o liquid.frag.qsb liquid.frag
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
  mat4 qt_Matrix;
  float qt_Opacity;
  float soft;      // radius of the melted joints
  float round_;    // corner radius
  float shade;     // strength of the shadow
  vec4 color;
  vec4 area;       // width and height of the window, the drawers' own corner radius (0 = round_), the island's (0 = a frame)
  vec4 hole;       // the frame's opening, or the island itself: left, top, right, bottom
  vec4 d0; vec4 d1; vec4 d2; vec4 d3; vec4 d4; vec4 d5; vec4 d6; vec4 d7;      // drawers, the same way
  vec4 lamp;       // the glow's colour and strength
  vec4 beam;       // distance from the frame's bar: normal x, y, offset (0 = everywhere), and how far the glow reaches
};

float slab(vec2 p, vec4 r, float rad) {
  vec2 h = (r.zw - r.xy) * 0.5, q = abs(p - r.xy - h) - h;
  float c = min(rad, min(h.x, h.y));
  q += c;
  return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - c;
}
float melt(float a, float b) {
  vec2 near = max(vec2(soft - a, soft - b), 0.0);
  return max(soft, min(a, b)) - length(near);
}
float add(float d, vec2 p, vec4 r) { return r.z <= r.x || r.w <= r.y ? d : melt(d, slab(p, r, area.z > 0.0 ? area.z : round_)); }

// Which way is out of a slab.
vec2 way(vec2 p, vec4 r, float rad) {
  vec2 h = (r.zw - r.xy) * 0.5, o = p - r.xy - h, q = abs(o) - h, s = vec2(o.x < 0.0 ? -1.0 : 1.0, o.y < 0.0 ? -1.0 : 1.0);
  q += min(rad, min(h.x, h.y));
  return q.x > 0.0 && q.y > 0.0 ? normalize(q) * s : q.x > q.y ? vec2(s.x, 0.0) : vec2(0.0, s.y);
}
// The island and its drawers share edges. Those must not swell, so only surfaces that meet at an angle melt.
void grow(inout float d, inout vec2 g, vec2 p, vec4 r) {
  if (r.z <= r.x || r.w <= r.y) return;
  float e = slab(p, r, round_), k;
  vec2 n = way(p, r, round_);
  k = soft * (1.0 - clamp(dot(g, n), 0.0, 1.0));
  float m = max(k, min(d, e)) - length(max(vec2(k - d, k - e), 0.0));
  vec2 mid = mix(g, n, smoothstep(-soft, soft, d - e));
  g = dot(mid, mid) > 0.0001 ? normalize(mid) : n;
  d = m;
}

void main() {
  vec2 p = qt_TexCoord0 * area.xy;
  float d;
  if (area.w > 0.0) {
    d = slab(p, hole, area.w);
    vec2 g = way(p, hole, area.w);
    grow(d, g, p, d0); grow(d, g, p, d1); grow(d, g, p, d2); grow(d, g, p, d3);
    grow(d, g, p, d4); grow(d, g, p, d5); grow(d, g, p, d6); grow(d, g, p, d7);
  } else {
    d = -slab(p, hole, round_);
    d = add(d, p, d0); d = add(d, p, d1); d = add(d, p, d2); d = add(d, p, d3);
    d = add(d, p, d4); d = add(d, p, d5); d = add(d, p, d6); d = add(d, p, d7);
  }
  float w = max(fwidth(d), 0.0001);
  float body = clamp(0.5 - d / w, 0.0, 1.0);
  float dark = d < 16.0 ? shade * pow(1.0 - clamp(d / 16.0, 0.0, 1.0), 2.0) * (1.0 - body) : 0.0;
  float far = 1.0 - clamp(d / beam.w, 0.0, 1.0), along = clamp((dot(p, beam.xy) + beam.z) / (beam.w * 3.0), 0.0, 1.0);
  float shine = min(0.29 - dark, lamp.a * far * far * (1.0 - along) * (1.0 - body));
  float a = color.a * body;
  fragColor = vec4(color.rgb * a + lamp.rgb * shine, a + dark + shine) * qt_Opacity;
}
