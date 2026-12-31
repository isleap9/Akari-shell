import QtQuick
// A drawer of the frame bar: a panel that pours out of one edge of the frame. This holds its place, its movement and its
// content; Liquid.qml draws the surface from `blob`.
Item {
  id: root
  required property var bar
  property string part                     // what PanelContent shows. Changing it while open turns one panel into the other
  required property string edge            // the edge it comes from
  property string align: "mid"             // along that edge: mid, start, end, fill, or `at` a point. start and end sit in a corner
  property real at: 0
  property bool open: false
  property real push: 0                    // room taken by another drawer on the same edge
  property real reach: 400                 // how much of the edge listens for the pointer
  readonly property bool sideways: edge === "left" || edge === "right"
  readonly property real roomW: bar.width - bar.inset("left") - bar.inset("right")
  readonly property real roomH: bar.height - bar.inset("top") - bar.inset("bottom")

  // Size, and the place along the edge.
  readonly property real wantW: Math.min(content.implicitWidth, roomW - 48)
  readonly property real wantH: align === "fill" ? roomH : Math.min(content.implicitHeight, roomH - 48)
  property real w: wantW
  property real h: wantH
  property real pos: along(sideways ? wantH : wantW)
  Behavior on w { enabled: root.grow > 0; Move { base: 440 } }
  Behavior on h { enabled: root.grow > 0 && root.align !== "fill"; Move { base: 440 } }
  Behavior on pos { enabled: root.grow > 0 && root.align === "at"; Move { base: 440 } }
  function along(size) {
    const a = bar.inset(sideways ? "top" : "left"), room = sideways ? roomH : roomW, last = a + room - size
    if (align === "end") return last
    if (align === "mid") return a + (room - size) / 2
    if (align !== "at") return a
    const p = at - size / 2, near = bar.melt * 2
    return p < a + near ? a : p > last - near ? last : p      // close to a corner it joins the corner
  }

  // Out and back. The content loads first, so building it can't eat the first frames of the movement.
  property bool set: false
  property real grow: open && set ? 1 : 0
  Behavior on grow { Move { base: 440 } }
  readonly property real size: sideways ? w : h
  readonly property real hidden: bar.melt + 8          // far enough behind the edge not to dent it
  readonly property real front: grow * (size + hidden) - hidden
  readonly property real depth: Math.max(0, front)
  Timer { id: soon; interval: 16; onTriggered: root.set = true }
  onOpenChanged: {
    if (open) { fade.stop(); content.opacity = 1; content.name = part; soon.restart() }
    else { soon.stop(); set = false; if (grow <= 0) content.name = "" }
  }
  onGrowChanged: if (grow <= 0 && !open) content.name = ""
  onPartChanged: if (open) fade.restart()
  function clear() { content.name = "" }
  SequentialAnimation {
    id: fade
    NumberAnimation { target: content; property: "opacity"; to: 0; duration: Theme.ms(90) }
    ScriptAction { script: content.name = root.part }
    NumberAnimation { target: content; property: "opacity"; to: 1; duration: Theme.ms(200); easing.type: Easing.OutCubic }
  }

  // The surface runs ahead of the panel when it moves fast, and settles on a spring. The clock stops once it is still.
  property real lead: 0
  property real leadV: 0
  property real sway: 0
  property real swayV: 0
  property real was: front
  property real wasPos: pos
  onFrontChanged: if (!wet.running) wet.running = Cfg.o.motion.speed > 0
  onPosChanged: if (!wet.running && grow > 0) wet.running = Cfg.o.motion.speed > 0
  FrameAnimation {
    id: wet
    onRunningChanged: if (running) { root.was = root.front; root.wasPos = root.pos }
    onTriggered: {
      const dt = Math.min(0.033, Math.max(0.001, frameTime)), cap = (v, m) => Math.max(-m, Math.min(m, v))
      const v = (root.front - root.was) / dt, s = (root.pos - root.wasPos) / dt
      root.was = root.front; root.wasPos = root.pos
      root.leadV = (root.leadV + (cap(v * 0.008, 30) - root.lead) * 240 * dt) / (1 + 17 * dt)
      root.lead += root.leadV * dt
      root.swayV = (root.swayV + (cap(s * 0.012, 30) - root.sway) * 240 * dt) / (1 + 17 * dt)
      root.sway += root.swayV * dt
      if (!v && !s && Math.abs(root.lead) + Math.abs(root.sway) < 0.15 && Math.abs(root.leadV) + Math.abs(root.swayV) < 3) { root.lead = root.leadV = root.sway = root.swayV = 0; stop() }
    }
  }
  // left, top, right, bottom of the surface, reaching into the frame on every side that touches it.
  readonly property vector4d blob: {
    if (front <= -hidden) return Qt.vector4d(0, 0, 0, 0)
    const back = hidden + 24, f = front + lead, thin = align === "fill" ? 0 : Math.max(-6, Math.min(10, lead * 0.3))
    const a = bar.inset(sideways ? "top" : "left"), z = a + (sideways ? roomH : roomW), len = sideways ? h : w
    const from = along2 - a < 0.5 || align === "start" ? a - back : along2 + thin + Math.min(0, sway), p2 = along2 + len
    const to = z - p2 < 0.5 || align === "end" || align === "fill" ? z + back : p2 - thin + Math.max(0, sway)
    const base = bar.inset(edge) + push
    return edge === "top" ? Qt.vector4d(from, base - back, to, base + f) : edge === "bottom" ? Qt.vector4d(from, bar.height - base - f, to, bar.height - base + back)
      : edge === "left" ? Qt.vector4d(base - back, from, base + f, to) : Qt.vector4d(bar.width - base - f, from, bar.width - base + back, to)
  }
  // Where it is now: `pos` moves by itself when it follows a point, and otherwise goes with the size.
  readonly property real along2: align === "at" ? pos : along(sideways ? h : w)

  width: sideways ? depth : w; height: sideways ? h : depth
  x: edge === "left" ? bar.inset("left") + push : edge === "right" ? bar.width - bar.inset("right") - push - depth : along2
  y: edge === "top" ? bar.inset("top") + push : edge === "bottom" ? bar.height - bar.inset("bottom") - push - depth : along2
  visible: depth > 0
  clip: true

  // Whether a point is on the part of the edge that opens this drawer, and whether it is over the open drawer.
  function touches(px, py) {
    if (bar.dist(edge, px, py) > (edge === bar.edge ? 3 : bar.rim)) return false
    const p = sideways ? py : px, a = bar.inset(sideways ? "top" : "left"), room = sideways ? roomH : roomW, len = Math.min(room, reach)
    const from = align === "end" ? a + room - len : align === "mid" ? a + (room - len) / 2 : a
    // On the bar's own edge the widgets come first, so the corner of the screen counts too.
    return p >= from && (p <= from + len || (align === "end" && edge === bar.edge))
  }
  function holds(px, py) {
    const g = bar.c.radius
    return visible && px >= x - g && px <= x + width + g && py >= y - g && py <= y + height + g
  }

  MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onWheel: (e) => e.accepted = true }
  Item {
    // Slides along with the drawer's front.
    width: root.w; height: root.h
    x: root.edge === "left" ? root.width - width : 0
    y: root.edge === "top" ? root.height - height : 0
    opacity: Math.max(0, Math.min(1, root.grow * 1.25))
    PanelContent {
      id: content
      bar: root.bar
      live: true                           // cleared here instead, once the drawer has folded away
      width: root.w; height: root.h
    }
  }
}
