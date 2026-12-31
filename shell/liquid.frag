#version 440
// The frame and its drawers as one liquid surface. Every shape is a distance field, and `melt` rounds the places where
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
  vec4 area;       // width and height of the window, then the drawers' own corner radius (0 = round_)
  vec4 hole;       // the frame's opening: left, top, right, bottom
  vec4 d0; vec4 d1; vec4 d2; vec4 d3; vec4 d4; vec4 d5; vec4 d6; vec4 d7;      // drawers, the same way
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

void main() {
  vec2 p = qt_TexCoord0 * area.xy;
  float d = -slab(p, hole, round_);
  d = add(d, p, d0); d = add(d, p, d1); d = add(d, p, d2); d = add(d, p, d3);
  d = add(d, p, d4); d = add(d, p, d5); d = add(d, p, d6); d = add(d, p, d7);
  float w = max(fwidth(d), 0.0001);
  float body = clamp(0.5 - d / w, 0.0, 1.0);
  float dark = d < 16.0 ? shade * pow(1.0 - clamp(d / 16.0, 0.0, 1.0), 2.0) * (1.0 - body) : 0.0;
  float a = color.a * body;
  fragColor = vec4(color.rgb * a, a + dark) * qt_Opacity;
}
