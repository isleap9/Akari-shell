import QtQuick
// Draws the frame bar and its drawers (Spill.qml) as one surface, so they bulge out of the edge and melt together.
ShaderEffect {
  id: root
  required property var bar
  property var drops: []                   // up to eight Spills
  readonly property real soft: bar.melt
  readonly property real round_: Math.max(1, bar.c.radius)
  readonly property real shade: bar.c.shadow && !Sys.game ? 0.28 : 0        // under 0.3, or Hyprland blurs behind it
  readonly property color color: Theme.glass
  readonly property vector4d area: Qt.vector4d(width, height, 0, 0)
  readonly property vector4d hole: Qt.vector4d(bar.inset("left"), bar.inset("top"), width - bar.inset("right"), height - bar.inset("bottom"))
  readonly property vector4d none: Qt.vector4d(0, 0, 0, 0)
  readonly property vector4d d0: drops[0]?.blob ?? none
  readonly property vector4d d1: drops[1]?.blob ?? none
  readonly property vector4d d2: drops[2]?.blob ?? none
  readonly property vector4d d3: drops[3]?.blob ?? none
  readonly property vector4d d4: drops[4]?.blob ?? none
  readonly property vector4d d5: drops[5]?.blob ?? none
  readonly property vector4d d6: drops[6]?.blob ?? none
  readonly property vector4d d7: drops[7]?.blob ?? none
  fragmentShader: Qt.resolvedUrl("liquid.frag.qsb")
}
