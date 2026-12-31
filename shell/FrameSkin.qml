import QtQuick
// A drawer's background: square where it touches the frame, with a curve on each side of it.
Item {
  id: skin
  required property var s
  readonly property string e: s.edge
  readonly property string a: s.align
  readonly property real j: Math.min(s.bar.c.radius, s.depth / 2)
  readonly property real r: s.x + s.width
  readonly property real b: s.y + s.height
  // Sides that touch the frame.
  readonly property bool onL: e === "left" || (!s.sideways && a === "start")
  readonly property bool onR: e === "right" || (!s.sideways && a === "end")
  readonly property bool onT: e === "top" || a === "fill"
  readonly property bool onB: e === "bottom" || a === "fill"
  visible: s.visible
  Rectangle {
    x: skin.s.x; y: skin.s.y; width: skin.s.width; height: skin.s.height; color: Theme.bg
    topLeftRadius: skin.onT || skin.onL ? 0 : skin.j; topRightRadius: skin.onT || skin.onR ? 0 : skin.j
    bottomLeftRadius: skin.onB || skin.onL ? 0 : skin.j; bottomRightRadius: skin.onB || skin.onR ? 0 : skin.j
  }
  Corner { size: skin.j; visible: skin.onT && !skin.onL; turn: 1; x: skin.s.x - size; y: skin.s.y }
  Corner { size: skin.j; visible: skin.onT && !skin.onR; turn: 0; x: skin.r; y: skin.s.y }
  Corner { size: skin.j; visible: skin.onB && !skin.onL; turn: 2; x: skin.s.x - size; y: skin.b - size }
  Corner { size: skin.j; visible: skin.onB && !skin.onR; turn: 3; x: skin.r; y: skin.b - size }
  Corner { size: skin.j; visible: skin.onL && !skin.onT; turn: 3; x: skin.s.x; y: skin.s.y - size }
  Corner { size: skin.j; visible: skin.onL && !skin.onB; turn: 0; x: skin.s.x; y: skin.b }
  Corner { size: skin.j; visible: skin.onR && !skin.onT; turn: 2; x: skin.r - size; y: skin.s.y - size }
  Corner { size: skin.j; visible: skin.onR && !skin.onB; turn: 1; x: skin.r - size; y: skin.b }
}
