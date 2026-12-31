import QtQuick
import qs.core
// Up to three rounded shapes that melt together where they meet, and a frame around `hole` if there is one. Uses the bar's liquid.frag.
ShaderEffect {
  property color fill: Theme.low
  // As plain numbers: Qt multiplies colours by their alpha before the shader, which does so again.
  readonly property vector4d color: Qt.vector4d(fill.r, fill.g, fill.b, fill.a)
  property real soft: 12               // how far shapes reach for each other
  property real corner: 16             // of the shapes
  property real round_: 16             // of the hole
  readonly property real shade: 0
  readonly property vector4d area: Qt.vector4d(width, height, corner, 0)
  property vector4d hole: Qt.vector4d(-9999, -9999, 9999, 9999)
  readonly property vector4d none: Qt.vector4d(0, 0, 0, 0)
  property vector4d d0: none
  property vector4d d1: none
  property vector4d d2: none
  readonly property vector4d d3: none
  readonly property vector4d d4: none
  readonly property vector4d d5: none
  readonly property vector4d d6: none
  readonly property vector4d d7: none
  fragmentShader: Qt.resolvedUrl("../shaders/liquid.frag.qsb")
}
