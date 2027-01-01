#version 440
// Melt.qml: a few rounded shapes that melt together, and a frame around an opening. The bar has liquid.frag.
// Rebuild after a change: /usr/lib/qt6/bin/qsb --qt6 -o melt.frag.qsb melt.frag
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
  mat4 qt_Matrix;
  float qt_Opacity;
  float soft;      // radius of the melted joints
  float round_;    // corner radius of the opening
  float corner;    // and of the shapes
  vec4 color;
  vec4 area;       // width and height
  vec4 hole;       // the opening: left, top, right, bottom
  vec4 d0; vec4 d1; vec4 d2;      // the shapes, the same way
};

float slab(vec2 p, vec4 r, float rad) {
  vec2 h = (r.zw - r.xy) * 0.5, q = abs(p - r.xy - h) - h;
  float c = min(rad, min(h.x, h.y));
  q += c;
  return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - c;
}
float add(float d, vec2 p, vec4 r) {
  if (r.z <= r.x || r.w <= r.y) return d;
  float e = slab(p, r, corner);
  return max(soft, min(d, e)) - length(max(vec2(soft - d, soft - e), 0.0));
}

void main() {
  vec2 p = qt_TexCoord0 * area.xy;
  float d = add(add(add(-slab(p, hole, round_), p, d0), p, d1), p, d2);
  float a = color.a * clamp(0.5 - d / max(fwidth(d), 0.0001), 0.0, 1.0);
  fragColor = vec4(color.rgb * a, a) * qt_Opacity;
}
