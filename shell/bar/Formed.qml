import QtQuick
import qs.core
// Liquid.qml for a generated bar that has a form: its pieces come from Bar.qml (`bits`) and take the place of the frame's bar or the island.
Liquid {
  id: root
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
  // One pixel outside the screen, so the wall itself never shows.
  readonly property vector4d wall: { const on = bar.walled ? 1 : 0, e = bar.edge; return e === "top" ? Qt.vector4d(0, 1, 1, on) : e === "bottom" ? Qt.vector4d(0, -1, height + 1, on) : e === "left" ? Qt.vector4d(1, 0, 1, on) : Qt.vector4d(-1, 0, width + 1, on) }
  fragmentShader: Qt.resolvedUrl("../shaders/form.frag.qsb")
}
