import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

// The bar and the panel that grows out of it. One bar, seven shapes:
//   live (three pieces, the middle one is the live island), frame (runs around the whole screen), hug (full, with curved
//   corners), full, floating, split and island. All of them are the same three segments, so switching shape or edge just
//   animates where the segments sit.
// The frame has drawers (Spill.qml) of its own on every edge, drawn as one surface by Liquid.qml: the dashboard at the top, search at the bottom, power, levels
// and the sidebar on the right (or the left when the bar is on the right), notifications and tools in the corners. Pointing at an edge or a bar icon opens some of
// them for as long as the pointer stays (`airy`).
// Everything else on the frame shares one popout, which glides along the bar and changes shape.
// The island (`pod`) has the same drawers, panels and pointing, only that all of them grow out of the island itself.
// On the other bars panels open in one of three ways: `merges` (the piece you pressed grows into the panel), `flush` (the panel pours out
// of the bar's edge) or floating next to the bar, when Settings > Bar > "Panels grow out of the bar" is off.
PanelWindow {
  id: win
  readonly property var c: Cfg.o.bar
  readonly property string style: c.style
  readonly property string edge: c.edge
  readonly property bool vertical: edge === "left" || edge === "right"
  readonly property bool far: edge === "bottom" || edge === "right"
  // With the bar on the right, the side drawers and corner ones move to the left so they stay off the bar's side.
  readonly property bool flipped: edge === "right" && !pod
  readonly property string drawerEdge: pod ? edge : flipped ? "left" : "right"      // the island's all come out of itself
  readonly property int t: c.size
  readonly property bool flat: style === "full" || style === "hug" || style === "frame"
  readonly property int rim: style === "frame" ? c.rim : 0      // the frame's thickness on the other three edges
  readonly property bool ringed: style === "frame"
  readonly property bool pod: style === "island" && c.join       // the island, with the frame's drawers growing out of it
  readonly property bool framed: ringed && c.join || pod        // with its drawers
  readonly property rect isle: Qt.rect(seg1.x, seg1.y, seg1.width, seg1.height)
  readonly property var isleTo: stage.plan.bg[1]                // where it is moving to: start and length along the edge
  // The island is as long as what it shows, with its widgets spread over that. Going from one panel to the next by pointing
  // it keeps its length (`held`), or the icons would run away from the pointer.
  readonly property real isleOwn: stage.plan.own ?? 0           // its length with nothing open
  readonly property real wants: pod ? Math.max(0, ...[popout, dashboard, finder, power, levels, sidebar, notices].map((s) => s.open ? (vertical ? s.bareH : s.bareW) : 0)) : 0
  property real held: 0
  readonly property real stretch: Math.max(wants, held)
  property real thick: ringed && away ? rim : t                 // a hidden bar shrinks into the frame
  Behavior on thick { Move { base: 400 } }
  function inset(e) { return pod ? (edge === e ? m + t : m) : edge === e ? thick : rim }          // how far the frame reaches in from an edge
  function dist(e, x, y) { return e === "left" ? x : e === "right" ? width - x : e === "top" ? y : height - y }
  readonly property real melt: pod ? Math.min(22, t / 2) : 22                                 // how round the joints between frame and drawers are
  readonly property int m: flat ? 0 : c.gap
  readonly property real r: flat ? 0 : Math.min(c.radius, t / 2)
  readonly property real len: vertical ? height : width
  readonly property real across: vertical ? width : height
  readonly property var hyprMonitor: Hyprland.monitorFor(screen)

  property string panel: ""
  readonly property var homes: ({})     // which widget owns which panel, for shortcuts
  onPanelChanged: Notifs.listed = panel === "controls"
  property bool hovering: hover.hovered || panel !== ""
  readonly property bool shrunk: style === "island" && c.compact && !hovering
  readonly property bool away: c.hide && !peek.running && (ringed ? !pinned && !nearBar && !boxed && !loose : !hovering && !(pod && telling))
  readonly property bool telling: notices.open || levels.open      // the island has something to say by itself
  signal settings()

  function dispatch(lua, plain) { Hyprland.dispatch(Hyprland.usingLua ? lua : plain) }
  property string mode: ""             // what the launcher starts in: clipboard, emoji or nothing
  function launch(m) { const same = panel === "launcher" && mode === m; if (panel === "launcher") { panel = ""; content.name = ""; finder.clear() } if (same) { close(); return } mode = m; open("launcher", null) }
  // The dashboard, on one of its tabs: today, perf or media.
  function dash(tab, item) { if (panel === "calendar" && Cfg.o.dash === tab) { airy ? airy = false : close(); return } if (tab) Cfg.set("dash", tab); if (panel !== "calendar") open("calendar", item) }
  function toggle(name, item) { panel !== name ? open(name, item) : airy ? airy = false : close() }      // a press keeps what pointing opened
  property var trayItem: null          // whose menu the "tray" panel shows
  function trayMenu(i, item, air) { if (panel === "tray" && trayItem === i) { if (airy) airy = !!air; else if (!air) close(); return } trayItem = i; open("tray", item, air) }
  // The frame's drawer for a panel. The other shapes have none and use `box`.
  // A widget's place along the bar. Taken from where its row is going, so it is right while the island still unfolds.
  function middle(i) {
    for (const r of [row0, row1, row2]) {
      let p = i
      while (p && p !== r) p = p.parent
      if (p) return r.at + (vertical ? i.mapToItem(r, 0, i.height / 2).y : i.mapToItem(r, i.width / 2, 0).x)
    }
    return vertical ? i.mapToItem(stage, 0, i.height / 2).y : i.mapToItem(stage, i.width / 2, 0).x
  }
  function spill(name) { return !framed ? null : ({ calendar: dashboard, launcher: finder, session: power, tools: pod ? null : tools, controls: c.controls === "sidebar" ? sidebar : null })[name] ?? popout }
  readonly property bool loose: framed && panel !== "" && spill(panel) === popout
  readonly property bool boxed: panel !== "" && !spill(panel)
  function open(name, item, air) {
    airy = !!air
    const fresh = !boxed
    const s = spill(name)
    if (s) {
      if (boxed) box.shut()
      let i = item ?? homes[name] ?? null
      if (i && !i.visible && !shrunk) i = null
      if (s === popout) popout.part = name
      stage.forceActiveFocus()
      if (name === "controls") Notifs.popups = []
      held = air && panel ? stretch : 0
      panel = name                       // first, since it unfolds a small island
      if (s === popout || pod) s.at = i ? middle(i) : len / 2
      return
    }
    let i = item ?? homes[name] ?? null
    if (i && !i.visible) i = null
    if (name === "launcher" && !vertical) i = null               // centred, like a search bar
    const sidebar = name === "controls" && c.controls === "sidebar"
    box.anchor = i ? (vertical ? i.mapToItem(stage, 0, i.height / 2).y : i.mapToItem(stage, i.width / 2, 0).x) : len / 2
    if (cells) {
      const at = stage.plan.bg.findIndex((b) => box.anchor >= b[0] && box.anchor <= b[0] + b[1])
      box.host = i && at >= 0 ? at : 1
    }
    content.name = name
    if (fresh) {
      box.snap = true
      box.side = sidebar && !cells
      if (merges) { const b = stage.plan.bg[box.host], x = far ? across - m - t : m; box.x = vertical ? x : b[0]; box.y = vertical ? b[0] : x; box.width = vertical ? t : b[1]; box.height = vertical ? b[1] : t; box.radius = win.r }
      else if (box.side) { box.place(); box.x = width - (edge === "right" ? m + t : rim); if (flush) box.width = 0 }
      else if (flush) { box.place(); box.fold() }
      else {
        // Start from the widget that was clicked, or the middle segment.
        const from = i ? i.mapToItem(stage, 0, 0) : null
        box.x = from ? from.x : seg1.x; box.y = from ? from.y : seg1.y
        box.width = from ? i.width : Math.max(t, seg1.width); box.height = from ? i.height : Math.max(t, seg1.height)
        box.radius = t / 2
      }
      box.snap = false
    }
    box.side = sidebar && !cells
    if (name === "controls") Notifs.popups = []     // they are listed in there
    panel = name
    swap.restart()
    box.place()
  }
  // Whether panels grow out of the bar itself, or float next to it.
  readonly property bool cells: c.join && (style === "live" || style === "split")       // each piece opens on its own
  readonly property bool merges: cells || (vertical && c.tall && !rim && style !== "island")
  // Room in the middle that doesn't run into the side pieces.
  readonly property bool overBar: cells && !vertical && content.name === "launcher"      // the search takes the island's place
  readonly property real spare: cells && !vertical ? len - 2 * Math.max(stage.plan.bg[0][1], stage.plan.bg[2][1]) - 2 * m - 24 : len - 160
  readonly property bool flush: c.join && !merges && (flat || style === "floating")
  function close() { if (boxed) box.shut(); panel = ""; mode = ""; soft = false; airy = false; held = 0 }

  // ---- the frame follows the pointer ----
  property bool airy: false            // opened by pointing, so it closes when the pointer leaves
  property bool pinned: false          // a hidden bar that was dragged out
  property bool nearBar: false
  property bool nearLevels: false
  property bool pointed: false         // the pointer is on a bar icon that has something to show
  onNearBarChanged: if (!nearBar) peek.restart()
  readonly property bool points: pod ? c.islandHover : c.hover      // opening by pointing is the user's choice, for each of the two
  readonly property bool lively: framed && points && !(pod && notices.open)      // the island does one thing at a time
  readonly property bool trayHover: Cfg.o.tray.popouts && (!framed || points)
  function point(name, item) { if (!lively || (panel && !airy) || rims.pressed) return; pointed = true; drift.stop(); if (panel !== name || box.from !== item) { box.from = item; open(name, item, true) } else if (loose) popout.at = middle(item) }
  function pointTray(i, item) { if (!trayHover || (panel && !airy) || rims.pressed) return; pointed = true; drift.stop(); trayMenu(i, item, true) }
  function trayHold(on) {
    if (panel !== "tray") return
    if (on) { pointed = true; drift.stop() }
    else { pointed = false; if (airy) drift.restart() }
  }
  // Bar icons with a small panel, and the one the pointer is at. It counts over the bar's full thickness, and stays the one
  // until the pointer reaches the next or is clearly past it.
  property var spots: []
  property var spot: null
  function spotAt(x, y) {
    const p = vertical ? y : x
    let best = null, room = 15
    for (const s of spots) {
      const h = s.host
      if (!h?.visible) continue
      const at = h.mapToItem(stage, 0, 0), a = vertical ? at.y : at.x, d = Math.max(a - p, p - a - (vertical ? h.height : h.width), 0)
      if (d < room && (d <= s.reach || s === spot)) { best = s; room = d }
    }
    return best
  }
  function look(s) {
    if (s) { spot = s; point(s.to, s.host); return }
    if (!spot) return
    const was = spot.to
    spot = null
    if (panel === was) unpoint()
  }
  // Whether a widget is under this point of the bar. The frame's drawers on the same edge open next to the widgets only.
  function widget(x, y) {
    const p = vertical ? y : x
    return [row0, row1, row2].some((r) => r.any && p >= (vertical ? r.y : r.x) - 4 && p <= (vertical ? r.y + r.height : r.x + r.width) + 4)
  }
  function unpoint() { if (spot) return; pointed = false; if (airy && (loose || panel === "tray")) drift.restart() }
  Timer { id: drift; interval: 300; onTriggered: if (win.airy && (win.loose || win.panel === "tray") && !win.pointed) win.close() }
  // Resting on the clock or the live island opens the dashboard. It waits a moment, as you cross it to reach the rest.
  Timer { id: dwell; interval: 220; onTriggered: if (win.lively && (!win.panel || win.airy) && win.nearBar) win.open("calendar", null, true) }
  function overHeart(x, y) {
    const h = homes.heart ?? homes.calendar
    if (!h?.visible) return false
    const at = h.mapToItem(stage, 0, 0), p = vertical ? y - at.y : x - at.x
    return p >= 0 && p <= (vertical ? h.height : h.width)
  }
  function track() {
    if (!ringed && !pod) return
    const on = hover.hovered, x = hover.point.position.x, y = hover.point.position.y
    nearBar = on && dist(edge, x, y) <= inset(edge) && (!pod || (vertical ? y >= isle.y && y <= isle.y + isle.height : x >= isle.x && x <= isle.x + isle.width))
    if (pod && (!nearBar || !lively || panel === "calendar" || !overHeart(x, y))) dwell.stop()
    else if (pod && !dwell.running) dwell.start()
    if (!lively || rims.pressed) return
    nearLevels = on && (pod ? levels.open && levels.holds(x, y) : levels.touches(x, y) || levels.holds(x, y))
    if (panel && !airy) {
      // A shortcut opened it; once pointed at, it goes when the pointer does.
      if (on && (panel === "calendar" || panel === "tools") && spill(panel).holds(x, y, 0)) airy = true
      return
    }
    if (!on) { spot = null; pointed = false; if (airy) close(); return }
    const at = pod || nearBar && widget(x, y) ? "" : dashboard.touches(x, y) ? "calendar" : tools.touches(x, y) ? "tools" : ""
    if (at) { if (panel !== at) open(at, null, true); return }
    look(nearBar ? spotAt(x, y) : null)
    if (!airy) return
    if (!loose) { if (!spill(panel).holds(x, y) && !(pod && nearBar)) close(); return }
    if (!nearBar && popout.holds(x, y)) drift.stop()
    else if (!nearBar) close()
    else if (!pointed && !drift.running) drift.restart()
  }
  // Scrolling on the bar: volume on its first half, brightness on the other.
  function scroll(at, d) { if (at < len / 2) Sys.setVolume(Sys.volume + d * Cfg.o.sound.step / 100); else Bright.step(d * 0.05, screen?.name) }

  // The levels show for a moment when they change.
  property bool showLevels: false
  readonly property bool tells: Cfg.o.island.flash && c.start.concat(c.center, c.end).includes("island")      // the live island shows them inside
  function popLevels() { if (!framed || pod && (panel || tells || notices.open) || !Cfg.o.sound.osd || settle.running || Hyprland.focusedMonitor?.name !== screen?.name) return; showLevels = true; fade.restart() }
  Timer { id: settle; interval: 2500; running: true }      // ignore the first readings after login
  Timer { id: fade; interval: 1800; onTriggered: win.showLevels = false }
  Connections { target: Sys; function onVolumeChanged() { win.popLevels() } function onMutedChanged() { win.popLevels() } }
  Connections { target: Bright; function onShown(v) { win.popLevels() } }

  Connections { target: Sys; function onLockedChanged() { if (Sys.locked && win.panel) win.close() } }

  // `soft` panels leave the keyboard and the rest of the screen alone: notifications, and files being dragged.
  property bool soft: false
  readonly property bool passive: soft || airy || panel === "notice"

  // Notifications on the live island. Toasts.qml shows them wherever the island can't.
  readonly property bool covered: hyprMonitor?.activeWorkspace?.hasFullscreen ?? false
  readonly property bool greets: Cfg.o.notif.island && !covered && framed || style === "live" && cells && Cfg.o.notif.island && !covered && !c.hide && (c.start.concat(c.center, c.end)).includes("island")
  readonly property bool host: greets && (pod ? !panel || airy : framed || !panel || panel === "notice") && (Notifs.on === screen?.name || !Notifs.on)
  onHostChanged: Notifs.claim(screen?.name, host)
  Component.onDestruction: Notifs.claim(screen?.name, false)
  Connections {
    target: Notifs
    function onPopupsChanged() {
      if (win.pod && win.airy && win.host && Notifs.popups.length) win.close()      // make room
      if (win.framed) { Notifs.claim(win.screen?.name, win.host); return }      // again, in case another bar let go of it
      if (Notifs.popups.length && win.host && !win.panel) win.open("notice", null)
      else if (!Notifs.popups.length && win.panel === "notice") win.close()
    }
  }

  WlrLayershell.namespace: "akari-bar"
  WlrLayershell.layer: WlrLayer.Top
  WlrLayershell.keyboardFocus: panel && !passive ? WlrKeyboardFocus.Exclusive : airy ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
  exclusionMode: ExclusionMode.Ignore
  anchors { top: true; bottom: true; left: true; right: true }
  color: "transparent"
  mask: Region {
    width: win.panel && !win.passive ? win.width : 0; height: win.panel && !win.passive ? win.height : 0
    Region { x: box.x; y: box.y; width: win.boxed ? box.width : 0; height: win.boxed ? box.height : 0 }
    Region { x: dashboard.x; y: dashboard.y; width: dashboard.open ? dashboard.width : 0; height: dashboard.open ? dashboard.height : 0 }
    Region { x: finder.x; y: finder.y; width: finder.open ? finder.width : 0; height: finder.open ? finder.height : 0 }
    Region { x: power.x; y: power.y; width: power.open ? power.width : 0; height: power.open ? power.height : 0 }
    Region { x: levels.x; y: levels.y; width: levels.open ? levels.width : 0; height: levels.open ? levels.height : 0 }
    Region { x: sidebar.x; y: sidebar.y; width: sidebar.open ? sidebar.width : 0; height: sidebar.open ? sidebar.height : 0 }
    Region { x: tools.x; y: tools.y; width: tools.open ? tools.width : 0; height: tools.open ? tools.height : 0 }
    Region { x: notices.x; y: notices.y; width: notices.open ? notices.width : 0; height: notices.open ? notices.height : 0 }
    Region { x: popout.x; y: popout.y; width: popout.open ? popout.width : 0; height: popout.open ? popout.height : 0 }
    // The frame itself listens for the pointer.
    Region { width: win.ringed ? win.width : 0; height: win.rim }
    Region { y: win.height - win.rim; width: win.ringed ? win.width : 0; height: win.rim }
    Region { width: win.rim; height: win.ringed ? win.height : 0 }
    Region { x: win.width - win.rim; width: win.rim; height: win.ringed ? win.height : 0 }
    Region { x: seg0.x; y: seg0.y; width: win.away ? 0 : seg0.width; height: win.away ? 0 : seg0.height }
    Region { x: seg1.x; y: seg1.y; width: win.away ? 0 : seg1.width; height: win.away ? 0 : seg1.height }
    Region { x: seg2.x; y: seg2.y; width: win.away ? 0 : seg2.width; height: win.away ? 0 : seg2.height }
    Region { item: sill }
  }

  // Reserves the space windows keep clear of.
  PanelWindow {
    screen: win.screen
    WlrLayershell.namespace: "akari-reserve"
    anchors { top: win.edge !== "bottom"; bottom: win.edge !== "top"; left: win.edge !== "right"; right: win.edge !== "left" }
    implicitWidth: 1; implicitHeight: 1
    exclusiveZone: win.c.hide && !win.pinned ? win.rim : win.t + win.m
    color: "transparent"
    mask: Region {}
  }

  // The frame's other three sides.
  Variants {
    model: win.rim ? ["top", "bottom", "left", "right"].filter((e) => e !== win.edge) : []
    PanelWindow {
      required property string modelData
      screen: win.screen
      WlrLayershell.namespace: "akari-reserve"
      anchors { top: modelData !== "bottom"; bottom: modelData !== "top"; left: modelData !== "right"; right: modelData !== "left" }
      implicitWidth: 1; implicitHeight: 1; exclusiveZone: win.rim
      color: "transparent"
      mask: Region {}
    }
  }

  // An edge strip that brings a hidden bar back.
  Item {
    id: sill
    readonly property int s: win.c.hide ? 3 : 0
    x: win.edge === "right" ? win.width - s : 0; y: win.edge === "bottom" ? win.height - s : 0
    width: win.vertical ? s : win.width; height: win.vertical ? win.height : s
  }
  // Drags that start on the frame pull its drawers out, or a hidden bar.
  MouseArea {
    id: rims
    property point from
    property string side
    anchors.fill: parent; enabled: win.ringed || win.pod
    onPressed: (e) => { from = Qt.point(e.x, e.y); side = win.dist(win.edge, e.x, e.y) <= win.inset(win.edge) ? "bar" : [win.framed ? win.drawerEdge : "right", "top", "bottom"].find((s) => win.dist(s, e.x, e.y) <= win.rim) ?? "" }
    onPositionChanged: (e) => {
      const dx = e.x - from.x, dy = e.y - from.y, put = (n) => { if (win.panel !== n) win.open(n, null) }
      if (side === "bar") {
        const d = win.dist(win.edge, e.x, e.y) - win.dist(win.edge, from.x, from.y)
        if (win.pod) { if (d > 30) put("calendar") }
        else if (Math.abs(d) > 20) win.pinned = d > 0
      }
      if (!win.framed || win.pod) return
      if (side === "top" && dy > 50) put("calendar")
      if (side === "bottom" && dy < -50) put("launcher")
      if (side === win.drawerEdge) {
        const mid = power.touches(from.x, from.y), inward = side === "left" ? dx : -dx
        if (inward > (mid ? 200 : 40)) put("controls")
        else if (mid && inward > 30) { if (win.panel !== "controls") put("session") }
      }
    }
    onReleased: win.track()
    onWheel: (e) => { if (win.dist(win.edge, e.x, e.y) <= win.inset(win.edge)) win.scroll(win.vertical ? e.y : e.x, e.angleDelta.y > 0 ? 1 : -1) }
  }
  MouseArea { anchors.fill: parent; enabled: win.panel && !win.passive; onClicked: win.close() }
  Timer { id: peek; interval: 500 }
  HoverHandler { id: hover; onHoveredChanged: { if (!hovered) peek.restart(); win.track() } onPointChanged: win.track() }

  Item {
    id: stage
    anchors.fill: parent
    focus: true
    Keys.onEscapePressed: win.close()
    property real slide: win.away && !win.ringed ? -(win.t + win.m) : 0
    Behavior on slide { Move { base: 360 } }
    transform: Translate { x: win.vertical ? (win.far ? -stage.slide : stage.slide) : 0; y: win.vertical ? 0 : (win.far ? -stage.slide : stage.slide) }

    // Where each segment's background and content sit along the bar.
    readonly property var plan: {
      const L = win.len, m = win.m, gap = 8, merged = win.flat || win.style === "floating"
      const a = win.shrunk ? 0 : row0.len, b = row1.len, c = win.shrunk ? 0 : row2.len
      if (win.style === "island") {
        const own = a + b + c, w = Math.max(own, win.stretch), x = (L - w) / 2, all = [x, w]
        return { own: own, at: [x, Math.max(x + a, Math.min((L - b) / 2, x + w - c - b)), x + w - c], bg: [all, all, all] }
      }
      const mid = Math.max(m + a + gap, Math.min((L - b) / 2, L - m - c - gap - b))
      return { at: [m, mid, L - m - c],
        bg: merged ? [[m, (L - 2 * m) * 0.6], [mid, b], [L * 0.4, L * 0.6 - m]] : [[m, a], [mid, b], [L - m - c, c]] }
    }

    component Seg: Rectangle {
      property int i
      readonly property var b: stage.plan.bg[i]
      readonly property real cross: win.far ? win.across - win.m - win.thick : win.m
      x: win.vertical ? cross : b[0]; y: win.vertical ? b[0] : cross
      width: win.vertical ? win.thick : b[1]; height: win.vertical ? b[1] : win.thick
      radius: win.r; color: Theme.bg
      visible: b[1] > 0
      Behavior on x { Move { base: 480 } }
      Behavior on y { Move { base: 480 } }
      Behavior on width { Move { base: 480 } }
      Behavior on height { Move { base: 480 } }
      Behavior on radius { NumberAnimation { duration: Theme.ms(300) } }
    }
    Liquid { visible: win.framed; anchors.fill: parent; bar: win; drops: [dashboard, finder, power, levels, sidebar, tools, notices, popout] }
    // Every other background is in here and fades as one, so overlaps don't show and text on top stays solid.
    Item {
    id: back
    anchors.fill: parent
    visible: !win.framed
    layer.enabled: Theme.opacity < 1 && visible
    opacity: Theme.opacity
    // The frame's sides, then the curved pieces where the bar (and frame) meet the screen.
    Repeater {
      model: win.rim ? ["top", "bottom", "left", "right"].filter((e) => e !== win.edge) : []
      Rectangle {
        required property string modelData
        readonly property bool up: modelData === "left" || modelData === "right"
        color: Theme.bg; width: up ? win.rim : win.width; height: up ? win.height : win.rim
        x: modelData === "right" ? win.width - win.rim : 0; y: modelData === "bottom" ? win.height - win.rim : 0
      }
    }
    Repeater {
      model: win.style === "frame" ? [0, 1, 2, 3] : win.style === "hug" ? ({ top: [0, 1], bottom: [3, 2], left: [0, 3], right: [1, 2] })[win.edge] : []
      Corner {
        required property int modelData
        readonly property bool r: modelData === 1 || modelData === 2
        readonly property bool b: modelData > 1
        size: win.c.radius; turn: modelData
        x: r ? win.width - size - win.inset("right") : win.inset("left"); y: b ? win.height - size - win.inset("bottom") : win.inset("top")
      }
    }
    Seg { id: seg0; i: 0 }
    Seg { id: seg1; i: 1 }
    Seg { id: seg2; i: 2 }

    // Where a flush panel meets the bar, the same curve again, so both read as one shape.
    component Join: Corner {
      size: Math.min(24, Theme.radius, (win.vertical || box.side ? box.width : box.height) / 2)
      visible: win.flush && box.visible && size > 1
    }
    Join { x: box.side ? box.x - size : win.vertical ? (win.far ? box.x + box.width - size : box.x) : box.x - size
      y: box.side ? box.y : win.vertical ? box.y - size : win.far ? box.y + box.height - size : box.y
      turn: box.side ? 1 : win.vertical ? (win.far ? 2 : 3) : win.far ? 2 : 1 }
    Join { x: box.side ? box.x - size : win.vertical ? (win.far ? box.x + box.width - size : box.x) : box.x + box.width
      y: box.side ? box.y + box.height - size : win.vertical ? box.y + box.height : win.far ? box.y + box.height - size : box.y
      turn: box.side ? 2 : win.vertical ? (win.far ? 1 : 0) : win.far ? 3 : 0 }


    // The panel's background. The panel itself is `box`, below.
    Rectangle { x: box.x; y: box.y; width: box.width; height: box.height; radius: box.radius; color: Theme.bg; opacity: box.opacity; visible: box.visible
      topLeftRadius: box.topLeftRadius; topRightRadius: box.topRightRadius; bottomRightRadius: box.bottomRightRadius; bottomLeftRadius: box.bottomLeftRadius }
    }

    // The frame's drawers.
    Spill { id: popout; bar: win; edge: win.edge; align: "at"; open: win.loose }
    Spill { id: dashboard; bar: win; part: "calendar"; edge: win.pod ? win.edge : "top"; reach: 880; open: win.framed && win.panel === "calendar" }
    Spill { id: finder; bar: win; part: "launcher"; edge: win.pod ? win.edge : "bottom"; open: win.framed && win.panel === "launcher" }
    Spill { id: power; bar: win; part: "session"; edge: win.drawerEdge; align: win.pod ? "at" : "mid"; push: win.pod ? 0 : sidebar.depth; reach: 560; open: win.framed && win.panel === "session" }
    Spill { id: levels; bar: win; part: "levels"; edge: win.drawerEdge; push: win.pod ? 0 : sidebar.depth + power.depth; open: win.framed && !win.covered && !(win.pod && (win.panel || notices.open)) && (win.showLevels || win.nearLevels) }
    Spill { id: sidebar; bar: win; part: "controls"; edge: win.drawerEdge; align: win.pod ? "at" : "fill"; open: win.framed && win.panel === "controls" && win.c.controls === "sidebar" }
    Spill { id: tools; bar: win; part: "tools"; edge: "bottom"; align: win.flipped ? "start" : "end"; reach: 432; open: win.ringed && win.framed && win.panel === "tools" }
    Spill { id: notices; bar: win; part: "notices"; push: !win.pod && popout.edge === edge && popout.x < x + width && popout.x + popout.width > x ? popout.depth : 0; edge: win.pod ? win.edge : Cfg.o.notif.pos.startsWith("top") ? "top" : "bottom"; align: win.pod ? "mid" : (Cfg.o.notif.pos.endsWith("left") !== win.flipped) ? "start" : "end"; open: win.framed && win.host && Notifs.popups.length > 0 }

    // The panel.
    Rectangle {
      id: box
      property bool snap: false
      property real anchor: 0
      property var from: null          // the bar icon it was opened from by pointing
      property int host: 1             // the segment that turns into the panel
      property bool side: false        // quick settings as a full-height sidebar
      readonly property var home: stage.plan.bg[win.cells ? host : 1]
      readonly property bool attach: !side && win.merges
      readonly property bool tall: attach && win.vertical && !win.cells && win.style !== "island"
      readonly property bool high: win.cells && !win.vertical && content.name === "controls" && win.c.controls === "sidebar"      // the sidebar, grown out of a piece
      readonly property real w: Math.min(content.implicitWidth, win.width - 16)
      readonly property real h: Math.min(content.implicitHeight, win.height - 32 - lead)
      readonly property real lead: attach && !win.overBar ? win.t : 0      // room for the bar itself
      function place() {
        if (side) {
          const g = win.flush ? 0 : 8, top = win.edge === "top" ? win.m + win.t + g : g + win.rim, low = win.edge === "bottom" ? win.m + win.t + g : g + win.rim
          width = w; height = win.height - top - low
          x = win.width - w - g - (win.edge === "right" ? win.m + win.t : win.rim); y = top; radius = win.flush ? 0 : Theme.radius
          return
        }
        const near = win.m + (attach ? 0 : win.t + (win.flush ? 0 : 8)), own = home[1]
        const W = win.vertical ? w + lead : attach ? Math.max(w, own) : w
        const H = win.vertical ? (tall ? win.height - 2 * win.m : attach ? Math.max(h, own) : h) : high ? win.height - 2 * win.m : h + lead
        const edge = win.flush ? win.m + win.r + 32 : 8
        const along = (size) => tall ? win.m : !attach ? Math.max(edge, Math.min(anchor - size / 2, win.len - size - edge))
          : win.cells && host === 0 ? home[0] : win.cells && host === 2 ? home[0] + own - size : Math.max(8, Math.min(home[0] + own / 2 - size / 2, win.len - size - 8))
        width = W; height = H
        x = win.vertical ? (win.far ? win.width - near - W : near) : along(W)
        y = win.vertical ? along(H) : (win.far ? win.height - near - H : near)
        radius = tall && win.flat ? 0 : Theme.radius
      }
      // Flush panels slide back into the bar's edge.
      function fold() {
        if (win.vertical) { if (win.far) x += width; width = 0 } else { if (win.far) y += height; height = 0 }
        const s = 0.82
        if (win.vertical) { y += height * (1 - s) / 2; height *= s } else { x += width * (1 - s) / 2; width *= s }
      }
      function shut() {
        if (side) { x = win.width - (win.edge === "right" ? win.m + win.t : win.rim); if (win.flush) width = 0 }
        else if (attach && !tall) {
          const b = home, c = win.far ? win.across - win.m - win.t : win.m
          x = win.vertical ? c : b[0]; y = win.vertical ? b[0] : c; width = win.vertical ? win.t : b[1]; height = win.vertical ? b[1] : win.t; radius = win.r
        }
        else if (tall) { width = win.t; if (win.far) x = win.width - win.m - win.t }
        else if (win.flush) fold()
        else { const s = 0.94; x += width * (1 - s) / 2; y += win.vertical ? height * (1 - s) / 2 : win.far ? height * (1 - s) : 0; width *= s; height *= s }
      }
      // A flush panel is square where it touches the bar.
      readonly property var square: !win.flush || side ? [] : ({ top: [0, 1], bottom: [2, 3], left: [0, 3], right: [1, 2] })[win.edge]
      topLeftRadius: square.includes(0) ? 0 : radius; topRightRadius: square.includes(1) ? 0 : radius
      bottomRightRadius: square.includes(2) ? 0 : radius; bottomLeftRadius: square.includes(3) ? 0 : radius
      onWChanged: if (win.boxed) place()
      onHChanged: if (win.boxed) place()
      onLeadChanged: if (win.boxed) place()
      onHomeChanged: if (win.boxed && attach) place()
      color: "transparent"
      border.width: Cfg.o.look.border && !attach && !win.flush ? 1 : 0; border.color: Theme.faint
      clip: true
      opacity: win.boxed ? 1 : 0
      visible: opacity > 0
      Behavior on opacity { NumberAnimation { duration: Theme.ms(win.boxed ? 60 : win.flush ? 420 : 300); easing.type: Easing.InQuint } }
      Behavior on x { enabled: !box.snap; Move { base: 440 } }
      Behavior on y { enabled: !box.snap; Move { base: 440 } }
      Behavior on width { enabled: !box.snap; Move { base: 440 } }
      Behavior on height { enabled: !box.snap; Move { base: 440 } }
      Behavior on radius { enabled: !box.snap; NumberAnimation { duration: Theme.ms(300) } }
      MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onWheel: (e) => e.accepted = true }
      PanelContent {
        id: content
        bar: win; live: win.boxed
        width: box.attach && !win.vertical ? Math.max(box.w, box.home[1]) : box.w     // use the whole island
        height: box.tall || box.side ? box.height : box.high ? win.height - 2 * win.m - box.lead : box.h
        x: win.vertical ? (win.far ? 0 : box.lead) : (box.width - width) / 2
        y: win.vertical ? (box.height - height) / 2 : win.far ? 0 : box.lead
        opacity: win.boxed ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.ms(140) } }
        NumberAnimation { id: swap; target: content; property: "rise"; from: 14; to: 0; duration: Theme.ms(380); easing.type: Easing.OutCubic }
      }
    }

    // Widgets, on top of everything so the panel can grow behind them.
    component Mods: Item {
      id: mods
      property int i
      property var names: []
      readonly property bool gone: (i !== 1 && win.shrunk) || (i === 1 && win.overBar && win.panel === "launcher")
      readonly property real len: names.length ? (win.vertical ? grid.implicitHeight : grid.implicitWidth) + (any ? pad * 2 : 0) : 0
      readonly property bool any: (win.vertical ? grid.implicitHeight : grid.implicitWidth) > 0
      readonly property int pad: win.style === "island" && i === 1 && Cfg.o.bar.start.concat(Cfg.o.bar.end).length ? 2 : 6
      readonly property real at: stage.plan.at[i] + pad
      readonly property real cross: win.far ? win.across - win.m - win.thick : win.m + win.thick - win.t      // slides out with a hiding frame
      x: win.vertical ? cross : at; y: win.vertical ? at : cross
      width: win.vertical ? win.t : Math.max(0, len - pad * 2); height: win.vertical ? Math.max(0, len - pad * 2) : win.t
      opacity: gone ? 0 : 1
      visible: opacity > 0
      Behavior on opacity { NumberAnimation { duration: Theme.ms(180) } }
      Behavior on x { Move { base: 480 } }
      Behavior on y { Move { base: 480 } }
      Along {
        id: grid
        vertical: win.vertical
        spacing: 4
        Repeater { model: mods.names; Mod { required property string modelData; name: modelData; bar: win } }
      }
    }
    // Files dragged over the bar land on the shelf.
    DropArea {
      x: win.vertical ? seg0.x : 0; y: win.vertical ? 0 : seg0.y; width: win.vertical ? win.t : win.width; height: win.vertical ? win.height : win.t
      enabled: Cfg.o.bar.shelf; keys: ["text/uri-list"]
      onEntered: if (win.panel !== "shelf" && !Shelf.lifting) { win.soft = true; win.open("shelf", null) }
      onDropped: (d) => { Shelf.take(d.urls); d.accept(Qt.CopyAction) }
    }
    Mods { id: row0; i: 0; names: win.c.start }
    Mods { id: row1; i: 1; names: win.c.center }
    Mods { id: row2; i: 2; names: win.c.end }
  }

  // Window maps need fresh positions after anything moves.
  Connections {
    target: Hyprland
    enabled: win.c.spaces === "maps" || win.c.spaces === "icons" || win.c.spaces === "symbols" || win.panel === "overview" || win.panel === "launcher"
    function onRawEvent(e) { if (/window|workspace|fullscreen/.test(e.name)) refresh.restart() }
  }
  Timer { id: refresh; interval: 120; onTriggered: Hyprland.refreshToplevels() }
}
