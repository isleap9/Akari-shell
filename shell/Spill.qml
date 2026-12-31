import QtQuick
// A drawer of the frame bar: a panel that pours out of one edge of the frame, on its own. Bar.qml draws its background
// through FrameSkin.qml, so the frame and all its drawers read as one shape.
Item {
  id: root
  required property var bar
  required property string part            // what PanelContent shows
  required property string edge            // the edge it comes from
  property string align: "mid"             // along that edge: mid, start, end or fill. start and end sit in a corner
  property bool open: false
  property real push: 0                    // room taken by another drawer on the same edge
  property real reach: 400                 // how much of the edge listens for the pointer
  readonly property bool sideways: edge === "left" || edge === "right"
  readonly property real roomW: bar.width - bar.inset("left") - bar.inset("right")
  readonly property real roomH: bar.height - bar.inset("top") - bar.inset("bottom")
  property real w: Math.min(content.implicitWidth, roomW - 48)
  property real h: align === "fill" ? roomH : Math.min(content.implicitHeight, roomH - 48)
  Behavior on w { enabled: root.grow === 1; Move { base: 380 } }
  Behavior on h { enabled: root.grow === 1 && root.align !== "fill"; Move { base: 380 } }
  property real grow: open ? 1 : 0
  Behavior on grow { Move { base: 440 } }
  readonly property real depth: Math.max(0, grow) * (sideways ? w : h)

  function along(room, size, a, b) { return align === "end" ? a + room - size : align === "mid" ? a + (room - size) / 2 : a }
  width: sideways ? depth : w; height: sideways ? h : depth
  x: edge === "left" ? bar.inset("left") + push : edge === "right" ? bar.width - bar.inset("right") - push - depth : along(roomW, w, bar.inset("left"))
  y: edge === "top" ? bar.inset("top") + push : edge === "bottom" ? bar.height - bar.inset("bottom") - push - depth : along(roomH, h, bar.inset("top"))
  visible: depth > 0
  clip: true

  onOpenChanged: if (open) content.name = part
  onGrowChanged: if (grow <= 0 && !open) content.name = ""
  function clear() { content.name = "" }

  // Whether a point is on the part of the edge that opens this drawer, and whether it is over the open drawer.
  function touches(px, py) {
    if (bar.dist(edge, px, py) > (edge === bar.edge ? 3 : bar.rim)) return false
    const p = sideways ? py : px, a = bar.inset(sideways ? "top" : "left"), room = sideways ? roomH : roomW, size = Math.min(room, reach)
    const from = along(room, size, a)
    return p >= from && p <= from + size
  }
  function holds(px, py) {
    const g = bar.c.radius
    return visible && px >= x - g && px <= x + width + g && py >= y - g && py <= y + height + g
  }

  MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onWheel: (e) => e.accepted = true }
  PanelContent {
    id: content
    bar: root.bar
    live: true                             // cleared here instead, once the drawer has folded away
    width: root.w; height: root.h
    // Slides along with the drawer's front.
    x: root.edge === "left" ? root.width - width : 0
    y: root.edge === "top" ? root.height - height : 0
  }
}
