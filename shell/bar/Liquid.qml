import QtQuick
import qs.core
// Draws the bar and its drawers (Spill.qml) as one surface, so they bulge out of it and melt together: the frame with its bulges
// (`segs` in Bar.qml), the island, or the pieces of a form (`bits`).
ShaderEffect {
  id: root
  required property var bar
  property var drops: []                   // up to ten Spills
  readonly property real soft: bar.melt
  readonly property real round_: Math.max(1, bar.c.radius)
  readonly property real shade: bar.c.shadow && !Sys.game ? 0.28 * (glower?.shadow ?? 1) : 0        // under 0.3, or Hyprland blurs behind it
  readonly property color color: Theme.glass
  property var glower: null                // Lamp.qml
  readonly property vector4d lamp: glower?.light ?? none      // no color: Qt multiplies those by their opacity
  // The frame only glows along the bar: how far a point is from there (normal x, y, offset), and how far the light reaches.
  readonly property vector4d beam: { const h = hole, e = bar.edge, r = glower?.reach ?? 1; return e === "top" ? Qt.vector4d(0, 1, -h.y, r) : e === "bottom" ? Qt.vector4d(0, -1, h.w, r) : e === "left" ? Qt.vector4d(1, 0, -h.x, r) : Qt.vector4d(-1, 0, h.z, r) }
  readonly property vector4d area: Qt.vector4d(width, height, bar.afloat && !bar.rimAt("top") && !bar.rimAt("bottom") && !bar.rimAt("left") && !bar.rimAt("right") ? 0.01 : round_, 0)      // without a frame an island has no corners around it either
  readonly property vector4d hole: Qt.vector4d(bar.drawn("left"), bar.drawn("top"), width - bar.drawn("right"), height - bar.drawn("bottom"))
  readonly property vector4d none: Qt.vector4d(0, 0, 0, 0)
  readonly property vector4d d0: drops[0]?.blob ?? none
  readonly property vector4d d1: drops[1]?.blob ?? none
  readonly property vector4d d2: drops[2]?.blob ?? none
  readonly property vector4d d3: drops[3]?.blob ?? none
  readonly property vector4d d4: drops[4]?.blob ?? none
  readonly property vector4d d5: drops[5]?.blob ?? none
  readonly property vector4d d6: drops[6]?.blob ?? none
  readonly property vector4d d7: drops[7]?.blob ?? none
  readonly property vector4d d8: drops[8]?.blob ?? none
  readonly property vector4d d9: drops[9]?.blob ?? none
  // Which drawers belong to the island, so they don't melt with the frame.
  function loose(i) { return drops[i]?.adrift ? 1 : 0 }
  readonly property vector4d l0: Qt.vector4d(loose(0), loose(1), loose(2), loose(3))
  readonly property vector4d l1: Qt.vector4d(loose(4), loose(5), loose(6), loose(7))
  readonly property vector2d l2: Qt.vector2d(loose(8), loose(9))
  // The frame's bulges. They reach past the edge of the screen, so only their inner corners show, until they let go of it.
  // Letting go starts just behind the frame, and the joint holds on until late, so a neck forms and breaks like that of a drop.
  readonly property real up: Math.max(0, Math.min(1, bar.lift))
  readonly property real foot: { const from = bar.rimAt(bar.edge) - bulge.x - 2; return up > 0 ? from + (bar.thick - bar.t - from) * up : -60 }
  function swell(i) { return bar.parted ? bar.slice(bar.segs[i].from, bar.segs[i].to, foot, bar.thick) : none }
  readonly property vector4d g0: swell(0)
  readonly property vector4d g1: swell(1)
  readonly property vector4d g2: swell(2)
  readonly property vector4d bulge: { const u = up, most = Math.max(1, (bar.thick - bar.rimAt(bar.edge)) / 2 * (1 - u) + bar.t / 2 * u), k = Math.max(0, Math.min(1, bar.whole)), r = Math.min(round_, most); return Qt.vector4d(r, form ? bar.walled ? soft : 0 : (r + (round_ - r) * k) * (1 - Math.pow(u, 4) * Math.min(1, bar.c.gap / 6)), form && bar.afloat ? 2 : !form && bar.lift > 0 ? 1 : 0, bar.parted ? 1 : 0) }

  // The pieces of a form, in place of the frame's bar or the island.
  readonly property var form: bar.form
  function rect(i) { return bar.bits[i]?.r ?? none }
  function kind(i) { return bar.bits[i]?.s ?? none }
  function tone(i, end) { return bar.bits[i]?.[end] ?? Qt.rgba(0, 0, 0, 0) }
  readonly property vector4d p0: rect(0)
  readonly property vector4d p1: rect(1)
  readonly property vector4d p2: rect(2)
  readonly property vector4d p3: rect(3)
  readonly property vector4d p4: rect(4)
  readonly property vector4d p5: rect(5)
  readonly property vector4d s0: kind(0)
  readonly property vector4d s1: kind(1)
  readonly property vector4d s2: kind(2)
  readonly property vector4d s3: kind(3)
  readonly property vector4d s4: kind(4)
  readonly property vector4d s5: kind(5)
  readonly property color c0: tone(0, "a")
  readonly property color c1: tone(1, "a")
  readonly property color c2: tone(2, "a")
  readonly property color c3: tone(3, "a")
  readonly property color c4: tone(4, "a")
  readonly property color c5: tone(5, "a")
  readonly property color e0: tone(0, "b")
  readonly property color e1: tone(1, "b")
  readonly property color e2: tone(2, "b")
  readonly property color e3: tone(3, "b")
  readonly property color e4: tone(4, "b")
  readonly property color e5: tone(5, "b")
  readonly property color line: form?.line ? Bars.paint(form.line.color) : Qt.rgba(0, 0, 0, 0)
  readonly property color glow: form?.glow ? Bars.paint(form.glow) : Qt.rgba(0, 0, 0, 1)
  readonly property vector4d trim: Qt.vector4d(form?.line?.width ?? 0, form?.glow ? 26 : 16, Math.max(0.01, form?.melt ?? 0), bar.vertical ? 1 : 0)
  fragmentShader: Qt.resolvedUrl("../shaders/liquid.frag.qsb")
}
