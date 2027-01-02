#version 440
// Rain and snow over the wallpaper (DeskSky.qml): a few layers, the far ones smaller, slower and fainter.
// Rebuild: /usr/lib/qt6/bin/qsb --qt6 -o sky.frag.qsb sky.frag
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
  mat4 qt_Matrix; float qt_Opacity;
  float time;
  vec4 area;      // width, height, 1 for snow, how much falls
};
float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float rain(vec2 p, float n) {
  float near = 1.0 - n * 0.3, wide = 46.0 * near, tall = 420.0 * near, len = 74.0 * near;
  p.x += p.y * 0.13;
  float col = floor(p.x / wide), own = hash(vec2(col, n + 7.0));
  float y = p.y - time * (1500.0 + 400.0 * own) * near + own * 900.0, row = floor(y / tall), fy = y - row * tall;
  float here = step(1.0 - area.w * 0.8, hash(vec2(col + n * 91.0, row)));
  float x = abs(p.x - (col + 0.2 + 0.6 * hash(vec2(row, col))) * wide);
  return here * smoothstep(1.5 * near + 0.5, 0.2, x) * smoothstep(0.0, len, fy) * step(fy, len) * (0.42 - 0.1 * n);
}
float snow(vec2 p, float n) {
  float near = 1.0 - n * 0.22, cell = 120.0 * near;
  p.x += sin(time * 0.5 + n * 2.1 + p.y * 0.004) * 22.0 * near;
  p.y -= time * 62.0 * near;
  p += n * 37.0;
  vec2 c = floor(p / cell);
  float r = hash(c + n * 17.0), here = step(1.0 - area.w * 0.85, hash(c.yx + n * 5.0));
  vec2 at = (c + 0.22 + 0.56 * vec2(hash(c + 3.1), hash(c + 8.7))) * cell;
  float size = (2.2 + 4.2 * r) * near;
  return here * smoothstep(size + 1.2, size - 1.2, length(p - at)) * (0.85 - 0.16 * n);
}
void main() {
  vec2 p = qt_TexCoord0 * area.xy;
  float a = 0.0;
  if (area.z > 0.5) for (int i = 0; i < 4; i++) a = max(a, snow(p, float(i)));
  else for (int i = 0; i < 3; i++) a += rain(p, float(i));
  a = min(a, 0.9) * qt_Opacity;
  fragColor = vec4(vec3(0.93, 0.97, 1.0) * a, a);
}
