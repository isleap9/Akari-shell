import QtQuick
import qs.core
import qs.panels
import qs.ui
// A drawer of the frame bar: a panel that pours out of one edge of the frame. This holds its place, its movement and its
// content; Liquid.qml draws the surface from `blob`.
// On the island (`bar.pod`) the surface starts as the island itself: a panel wider than the island takes its whole shape
// along, a smaller one pours out underneath it.
Item {
  id: root
  required property var bar
  property string part                     // what PanelContent shows. Changing it while open turns one panel into the other
  required property string edge            // the edge it comes from
  property string align: "mid"             // along that edge: mid, start, end, fill, or `at` a point. start and end sit in a corner
  property real at: 0
  property bool open: false
  property real push: 0                    // room taken by another drawer on the same edge
  property real reach: 400                 // how long it counts as before it has been open once
  readonly property bool sideways: edge === "left" || edge === "right"
  readonly property bool pod: bar.pod
  // The island along its edge: where it is going to be, and where it is now.
  readonly property real isleAt: bar.pod ? bar.isleTo[0] : 0
  readonly property real isleLen: bar.pod ? bar.isleTo[1] : 0
  readonly property real nowAt: bulge ? bulge.from : sideways ? bar.isle.y : bar.isle.x
  readonly property real nowEnd: bulge ? bulge.to : nowAt + (sideways ? bar.isle.height : bar.isle.width)
  // The bulge of the frame it comes out of, if there is one over it. It opens up from there, as on the island.
  readonly property var bulge: !pod && edge === bar.edge && grow > 0 ? bar.bulgeFor(along2, along2 + (sideways ? h : w)) : null
  readonly property bool over: pod && (sideways ? bareH : bareW) > bar.isleOwn - bar.melt * 2
  function fit(size) { return pod && size < isleLen && isleLen - size < bar.melt * 8 ? isleLen : size }      // no slivers beside it
  readonly property real roomW: bar.width - bar.inset("left") - bar.inset("right")
  readonly property real roomH: bar.height - bar.inset("top") - bar.inset("bottom")

  // Size, and the place along the edge.
  readonly property real bareW: Math.min(content.implicitWidth, roomW - 48)
  readonly property real wantW: sideways ? bareW : fit(bareW)
  readonly property real bareH: align === "fill" ? roomH : Math.min(content.implicitHeight, roomH - 48)
  readonly property real wantH: sideways ? fit(bareH) : bareH
  property real w: wantW
  property real h: wantH
  property real pos: along(sideways ? wantH : wantW)
  Behavior on w { enabled: root.grow > 0; Move { base: 440 } }
  Behavior on h { enabled: root.grow > 0 && root.align !== "fill"; Move { base: 440 } }
  Behavior on pos { enabled: root.grow > 0 && root.align === "at"; Move { base: 440 } }
  function along(size) {
    if (pod) {
      const lo = bar.inset(sideways ? "top" : "left"), hi = lo + (sideways ? roomH : roomW) - size, end = isleAt + isleLen - size
      if (size >= isleLen || align === "mid") return Math.max(lo, Math.min(hi, isleAt + (isleLen - size) / 2))
      const q = at - size / 2, by = bar.melt * 2
      return q < isleAt + by ? isleAt : q > end - by ? end : q
    }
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
  readonly property real front: over ? Math.max(0, grow) * size : grow * (size + hidden) - hidden
  readonly property real depth: Math.max(0, front)
  Timer { id: soon; interval: 16; onTriggered: root.set = true }
  onOpenChanged: {
    if (open) { fade.stop(); content.opacity = 1; content.name = part; soon.restart() }
    else { soon.stop(); set = false; if (grow <= 0) content.name = "" }
  }
  onGrowChanged: { if (grow <= 0 && !open) content.name = ""; else if (grow >= 1) seen = sideways ? h : w }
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
    if (pod) {
      if (grow <= 0 || front <= -hidden) return Qt.vector4d(0, 0, 0, 0)
      const thin = Math.max(-6, Math.min(10, lead * 0.3)), i = bar.isle, near = push + front + lead
      const p = a0 + thin + Math.min(0, sway), q = a1 - thin + Math.max(0, sway)
      const thin2 = (sideways ? i.width : i.height) * (1 - bar.fuse)      // a bar in pieces is still flowing together behind it
      return edge === "top" ? Qt.vector4d(p, i.y + thin2, q, i.y + i.height + near) : edge === "bottom" ? Qt.vector4d(p, i.y - near, q, i.y + i.height - thin2)
        : edge === "left" ? Qt.vector4d(i.x + thin2, p, i.x + i.width + near, q) : Qt.vector4d(i.x - near, p, i.x + i.width - thin2, q)
    }
    if (front <= -hidden) return Qt.vector4d(0, 0, 0, 0)
    const back = hidden + 24, f = front + lead, thin = align === "fill" ? 0 : Math.max(-6, Math.min(10, lead * 0.3))
    const a = bar.inset(sideways ? "top" : "left"), z = a + (sideways ? roomH : roomW), len = sideways ? h : w
    const from = along2 - a < 0.5 || align === "start" ? a - back : a0 + thin + Math.min(0, sway), p2 = along2 + len
    const to = z - p2 < 0.5 || align === "end" || align === "fill" ? z + back : a1 - thin + Math.max(0, sway)
    const low = bulge ? bar.inset(edge) : bar.drawn(edge), base = low + (bar.inset(edge) - low) * Math.max(0, Math.min(1, grow)) + push
    return edge === "top" ? Qt.vector4d(from, base - back, to, base + f) : edge === "bottom" ? Qt.vector4d(from, bar.height - base - f, to, bar.height - base + back)
      : edge === "left" ? Qt.vector4d(base - back, from, base + f, to) : Qt.vector4d(bar.width - base - f, from, bar.width - base + back, to)
  }
  // Where it is now: `pos` moves by itself when it follows a point, and otherwise goes with the size.
  readonly property real along2: align === "at" ? pos : along(sideways ? h : w)
  readonly property real wantLen: sideways ? wantH : wantW
  readonly property real wantDepth: sideways ? wantW : wantH

  // The stretch of the edge it covers. On the island that opens up from the island's own ends.
  readonly property real part_: Math.max(0, grow)
  function from(v) { return Math.max(nowAt, Math.min(nowEnd, v)) }
  readonly property real a0: pod || bulge ? from(along2) + (along2 - from(along2)) * part_ : along2
  readonly property real a1: { const e = along2 + (sideways ? h : w); return pod || bulge ? from(e) + (e - from(e)) * part_ : e }

  width: sideways ? depth : Math.max(0, a1 - a0); height: sideways ? Math.max(0, a1 - a0) : depth
  x: edge === "left" ? bar.inset("left") + push : edge === "right" ? bar.width - bar.inset("right") - push - depth : a0
  y: edge === "top" ? bar.inset("top") + push : edge === "bottom" ? bar.height - bar.inset("bottom") - push - depth : a0
  visible: depth > 0
  clip: true

  // Where it will sit once fully open. The mask uses this so the pointer can move into a drawer while it grows.
  readonly property rect target: {
    const d = wantDepth, len = wantLen
    const x = edge === "left" ? bar.inset("left") + push : edge === "right" ? bar.width - bar.inset("right") - push - d : pos
    const y = edge === "top" ? bar.inset("top") + push : edge === "bottom" ? bar.height - bar.inset("bottom") - push - d : pos
    return Qt.rect(x, y, sideways ? d : len, sideways ? len : d)
  }
  readonly property rect maskArea: open ? target : Qt.rect(0, 0, 0, 0)

  // Where it listens for the pointer on the frame: along the edge it counts as long as it is, or was when it last stood open,
  // plus the corner radius at both ends. `within` adds how far it reaches from the edge of the screen right now. A closed
  // drawer on the bar's own edge takes only the last pixels of the screen, or crossing the bar would open it, unless a drag
  // (`all`) starts there. An open drawer counts at its full size, so the pointer can outrun it while it grows.
  property real seen: 0
  function spans(px, py) {
    const p = sideways ? py : px, g = bar.c.radius
    const len = open ? wantLen : grow > 0 ? (sideways ? h : w) : seen || reach
    const a = open ? pos : grow > 0 ? along2 : along(len)
    return p >= a - g && p <= a + len + g
  }
  function within(px, py, corner, all) {
    const deep = open ? wantDepth : align === "at" ? 0 : depth
    const lim = deep > 0 || all || edge !== bar.edge ? Math.max(2, (deep > 0 ? bar.inset(edge) : bar.insetAt(edge, px, py)) + push + deep) + (corner ? bar.c.radius : 0) : 3
    return bar.dist(edge, px, py) <= lim && spans(px, py)
  }
  // Whether it is over the open drawer, with some room around it.
  function holds(px, py, near) {
    const g = near ?? bar.c.radius
    return visible && px >= x - g && px <= x + width + g && py >= y - g && py <= y + height + g
  }

  // Its empty parts can be dragged, to push it back.
  MouseArea {
    anchors.fill: parent
    acceptedButtons: Qt.AllButtons
    onPressed: (e) => { const p = mapToItem(null, e.x, e.y); root.bar.press(p.x, p.y, true) }
    onPositionChanged: (e) => { const p = mapToItem(null, e.x, e.y); root.bar.pull(p.x, p.y) }
    onReleased: root.bar.release()
    onCanceled: root.bar.release()
    onWheel: (e) => e.accepted = true
  }
  Item {
    // Slides along with the drawer's front.
    width: root.w; height: root.h
    x: root.edge === "left" ? root.width - width : root.sideways ? 0 : root.along2 - root.a0
    y: root.edge === "top" ? root.height - height : root.sideways ? root.along2 - root.a0 : 0
    opacity: Math.max(0, Math.min(1, root.grow * 1.25))
    PanelContent {
      id: content
      bar: root.bar
      width: root.pod && !root.sideways ? Math.min(root.w, root.bareW) : root.w; height: root.pod && root.sideways ? Math.min(root.h, root.bareH) : root.h
      x: (root.w - width) / 2; y: (root.h - height) / 2
    }
  }
}
