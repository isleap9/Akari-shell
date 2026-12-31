#version 440
// Fades the top and bottom fifth of a scrolling page. Rebuild after a change: /usr/lib/qt6/bin/qsb --qt6 -o fade.frag.qsb fade.frag
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(binding = 1) uniform sampler2D source;
layout(std140, binding = 0) uniform buf {
  mat4 qt_Matrix;
  float qt_Opacity;
  float head;      // how much is left at the very top, 0 to 1
  float foot;
};
void main() {
  float y = qt_TexCoord0.y;
  float a = mix(head, 1.0, clamp(y / 0.2, 0.0, 1.0)) * mix(foot, 1.0, clamp((1.0 - y) / 0.2, 0.0, 1.0));
  fragColor = texture(source, qt_TexCoord0) * a * qt_Opacity;
}
