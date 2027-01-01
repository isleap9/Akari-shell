#version 440
// A small screen with a bar on it, for Settings > Bar (SetStage.qml): the frame, and three pieces that melt into it or float.
// Rebuild: /usr/lib/qt6/bin/qsb --qt6 -o stage.frag.qsb stage.frag
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
  mat4 qt_Matrix; float qt_Opacity;
  vec4 area;                 // width, height, how round the frame is, how much pieces melt
  vec4 hole;                 // the screen inside the frame: left, top, right, bottom
  vec4 a; vec4 b; vec4 c;    // the pieces, the same way
  vec4 tone;
  vec4 line;                 // a thin outline, so a dark bar shows on a dark wallpaper
  float bend;                // how round the pieces are
};
float box(vec2 p, vec4 r, float k) {
  vec2 h = (r.zw - r.xy) * 0.5;
  k = min(k, max(0.0, min(h.x, h.y)));
  vec2 q = abs(p - (r.xy + r.zw) * 0.5) - h + k;
  return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - k;
}
float melt(float x, float y, float k) { float h = max(k - abs(x - y), 0.0) / max(k, 0.001); return min(x, y) - h * h * k * 0.25; }
void main() {
  vec2 p = qt_TexCoord0 * area.xy;
  float d = -box(p, hole, area.z);
  float bar = min(min(a.z - a.x > 1.0 && a.w - a.y > 1.0 ? box(p, a, bend) : 999.0, b.z - b.x > 1.0 && b.w - b.y > 1.0 ? box(p, b, bend) : 999.0), c.z - c.x > 1.0 && c.w - c.y > 1.0 ? box(p, c, bend) : 999.0);
  d = melt(d, bar, area.w);
  float body = clamp(0.5 - d, 0.0, 1.0) * tone.a, shade = 0.28 * exp(-max(d, 0.0) * 0.35) * (1.0 - body);
  float rim = clamp(1.2 - abs(d + 0.6), 0.0, 1.0) * line.a;
  fragColor = vec4(mix(tone.rgb * body, line.rgb, rim), max(body + shade, rim)) * qt_Opacity;
}
