import QtQuick
import qs.core
// Draws the frame or the island and its drawers (Spill.qml) as one surface, so they bulge out of it and melt together.
ShaderEffect {
  id: root
  required property var bar
  property var drops: []                   // up to eight Spills
  readonly property real soft: bar.melt
  readonly property real round_: Math.max(1, bar.c.radius)
  readonly property real shade: bar.c.shadow && !Sys.game ? 0.28 * (glower?.shadow ?? 1) : 0        // under 0.3, or Hyprland blurs behind it
  readonly property color color: Theme.glass
  property var glower: null                // Lamp.qml
  readonly property vector4d lamp: glower?.light ?? none      // no color: Qt multiplies those by their opacity
  // The frame only glows along the bar: how far a point is from there (normal x, y, offset), and how far the light reaches.
  readonly property vector4d beam: { const h = hole, e = bar.edge, r = glower?.reach ?? 1; return bar.pod ? Qt.vector4d(0, 0, 0, r) : e === "top" ? Qt.vector4d(0, 1, -h.y, r) : e === "bottom" ? Qt.vector4d(0, -1, h.w, r) : e === "left" ? Qt.vector4d(1, 0, -h.x, r) : Qt.vector4d(-1, 0, h.z, r) }
  readonly property vector4d area: Qt.vector4d(width, height, 0, bar.pod ? Math.max(1, bar.r) : 0)
  readonly property vector4d hole: bar.pod ? Qt.vector4d(bar.isle.x, bar.isle.y, bar.isle.x + bar.isle.width, bar.isle.y + bar.isle.height) : Qt.vector4d(bar.drawn("left"), bar.drawn("top"), width - bar.drawn("right"), height - bar.drawn("bottom"))
  readonly property vector4d none: Qt.vector4d(0, 0, 0, 0)
  readonly property vector4d d0: drops[0]?.blob ?? none
  readonly property vector4d d1: drops[1]?.blob ?? none
  readonly property vector4d d2: drops[2]?.blob ?? none
  readonly property vector4d d3: drops[3]?.blob ?? none
  readonly property vector4d d4: drops[4]?.blob ?? none
  readonly property vector4d d5: drops[5]?.blob ?? none
  readonly property vector4d d6: drops[6]?.blob ?? none
  readonly property vector4d d7: drops[7]?.blob ?? none
  fragmentShader: Qt.resolvedUrl("../shaders/liquid.frag.qsb")
}
