import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.core
import qs.services
import qs.ui

// The bar, in one of two shapes, and the panels that grow out of it. Liquid.qml draws the bar and its drawers (Spill.qml)
// as one surface.
//   frame (`ringed`): runs around the whole screen and has drawers on every edge: the dashboard at the top, search at the
//     bottom, power, levels and the sidebar on the right (or the left when the bar is on the right), notifications and tools
//     in the corners. Everything else shares one popout, which glides along the bar and changes shape.
//   island (`pod`): a pill that grows into its panels. It has the same drawers, all coming out of the island itself.
// Pointing at an edge or a bar icon can open some of them for as long as the pointer stays (`airy`).
PanelWindow {
  id: win
  readonly property var c: Cfg.o.bar
  readonly property string style: c.style
  readonly property string edge: c.edge
  readonly property bool vertical: edge === "left" || edge === "right"
  readonly property bool far: edge === "bottom" || edge === "right"
  // With the bar on the right, the side drawers and corner ones move to the left so they stay off the bar's side.
  readonly property bool flipped: ringed && edge === "right"
  readonly property string drawerEdge: pod ? edge : flipped ? "left" : "right"      // the island's all come out of itself
  readonly property int t: c.size
  readonly property bool pod: style === "island"
  readonly property bool ringed: !pod
  readonly property int rim: ringed ? c.rim : 0                 // the frame's thickness on the other three edges
  readonly property rect isle: Qt.rect(slab.x, slab.y, slab.width, slab.height)
  readonly property var isleTo: stage.plan.bg                   // where it is moving to: start and length along the edge
  // The island is as long as what it shows, with its widgets spread over that. Going from one panel to the next by pointing
  // it keeps its length (`held`), or the icons would run away from the pointer.
  readonly property real isleOwn: stage.plan.own                // its length with nothing open
  readonly property real wants: pod ? Math.max(0, ...[popout, dashboard, finder, power, levels, sidebar, notices].map((s) => s.open ? (vertical ? s.bareH : s.bareW) : 0)) : 0
  property real held: 0
  readonly property real stretch: Math.max(wants, held)
  property real thick: ringed && away ? rim : t                 // a hidden bar shrinks into the frame
  Behavior on thick { Move { base: 400 } }
  function inset(e) { return pod ? (edge === e ? m + t : m) : edge === e ? thick : rim }          // how far the frame reaches in from an edge
  // A generated bar can have a form (see Bars.qml): pieces that take the place of the frame's bar or the island. While something
  // is open on the bar's edge they flow together into the plain shape (`fuse`), so the drawers work the same for every form.
  readonly property var form: Bars.formOf(c.form)
  readonly property bool busy: pod ? stretch > 0 || telling : [popout, dashboard, finder, power, levels, sidebar, tools, notices].some((s) => s.open && s.edge === edge)      // something is open on the bar's edge
  readonly property bool whole: !form || busy
  property real joined: whole ? 1 : 0
  Behavior on joined { enabled: !!win.form; Move { base: 440 } }
  readonly property real fuse: Math.max(0, Math.min(1, joined))
  readonly property bool walled: !!form && pod && form.pieces.some((p) => p.edge)
  function drawn(e) { return form && ringed && e === edge ? rim + (thick - rim) * fuse : inset(e) }      // how far the frame is drawn in from an edge
  readonly property var bits: form ? form.pieces.map(bit) : []
  function bit(p) {
    const row = ({ start: row0, center: row1, end: row2 })[p.on], f = fuse, mix = (a, b) => a + (b - a) * f
    const all = vertical ? [slab.y, slab.height] : [slab.x, slab.width]
    if (row && !(row.any && row.opacity > 0)) return null
    const base = p.on === "screen" ? [0, len] : row ? [(vertical ? row.y : row.x) - row.pad, row.len * row.opacity] : all
    let a = base[0] + base[1] * p.span[0] - p.grow[0], z = base[0] + base[1] * p.span[1] + p.grow[1], lo = p.edge ? -60 : m + thick * p.cross[0], hi = m + thick * p.cross[1]
    if (p.cut) { const i = (a + z) / 2, j = (lo + hi) / 2; a = mix(a, i); z = mix(z, i); lo = mix(lo, j); hi = mix(hi, j) }
    else { a = mix(a, all[0]); z = mix(z, all[0] + all[1]); lo = mix(lo, walled || ringed ? -60 : m); hi = mix(hi, m + thick) }
    const paint = (role) => { const x = Bars.fill(role), y = Theme.glass, o = (form.opacity ?? Theme.opacity * 100) / 100; return Qt.rgba(mix(x.r, y.r), mix(x.g, y.g), mix(x.b, y.b), mix(o, y.a)) }
    return {
      r: edge === "top" ? Qt.vector4d(a, lo, z, hi) : edge === "bottom" ? Qt.vector4d(a, height - hi, z, height - lo) : edge === "left" ? Qt.vector4d(lo, a, hi, z) : Qt.vector4d(width - hi, a, width - lo, z),
      s: Qt.vector4d(mix(p.radius ?? c.radius, pod ? r : c.radius), ["round", "cut", "scoop"].indexOf(p.corner), p.cut ? 1 : 0, mix(p.slant, 0)), a: paint(p.fill), b: paint(p.fade ?? p.fill)
    }
  }
  function dist(e, x, y) { return e === "left" ? x : e === "right" ? width - x : e === "top" ? y : height - y }
  readonly property real melt: pod ? Math.min(22, t / 2) : 22                                 // how round the joints between frame and drawers are
  readonly property int m: pod ? c.gap : 0
  readonly property real r: pod ? Math.min(c.radius, t / 2) : 0
  readonly property real len: vertical ? height : width
  readonly property real across: vertical ? width : height
  readonly property var hyprMonitor: Hyprland.monitorFor(screen)

  property string panel: ""
  readonly property var homes: ({})     // which widget owns which panel, for shortcuts
  onPanelChanged: Notifs.listed = panel === "controls"
  property bool hovering: hover.hovered || panel !== ""
  readonly property bool shrunk: pod && c.compact && !hovering
  readonly property bool away: c.hide && (ringed ? !pinned && !lured && !loose : !peek.running && !hovering && !telling)
  readonly property bool telling: notices.open || levels.open      // the island has something to say by itself
  signal settings()

  function dispatch(lua, plain) { Hyprland.dispatch(Hyprland.usingLua ? lua : plain) }
  property string mode: ""             // what the launcher starts in: clipboard, emoji, translate or nothing
  function launch(m) { const same = panel === "launcher" && mode === m; if (panel === "launcher") { panel = ""; finder.clear() } if (same) { close(); return } mode = m; open("launcher", null) }
  // The dashboard, on one of its tabs: today, perf or media.
  function dashOk(tab) { return ({ today: Cfg.o.dashboard.showDashboard, media: Cfg.o.dashboard.showMedia, perf: Cfg.o.dashboard.showPerformance, weather: Cfg.o.dashboard.showWeather, ai: Cfg.o.dashboard.showAi })[tab] ?? true }
  function dash(tab, item) {
    if (!Cfg.o.dashboard.enabled || (tab && !dashOk(tab))) return
    if (panel === "dashboard" && Cfg.o.dash === tab) { airy && !glance(panel) ? airy = false : close(); return }
    if (tab) Cfg.set("dash", tab)
    if (panel !== "dashboard") open("dashboard", item)
  }
  readonly property bool aiTab: Cfg.o.dashboard.enabled && Cfg.o.dashboard.showAi      // the chat is a tab of the dashboard
  function toggle(name, item) { if (name === "ai" && aiTab) { dash("ai", item); return } panel !== name ? open(name, item) : airy && !glance(name) ? airy = false : close() }      // a press keeps what pointing opened
  property var trayItem: null          // whose menu the "tray" panel shows
  function trayMenu(i, item, air) { if (panel === "tray" && trayItem === i) { if (airy) airy = !!air; else if (!air) close(); return } trayItem = i; open("tray", item, air) }
  // A widget's place along the bar. Taken from where its row is going, so it is right while the island still unfolds.
  function middle(i) {
    for (const r of [row0, row1, row2]) {
      let p = i
      while (p && p !== r) p = p.parent
      if (p) return r.at + (vertical ? i.mapToItem(r, 0, i.height / 2).y : i.mapToItem(r, i.width / 2, 0).x)
    }
    return vertical ? i.mapToItem(stage, 0, i.height / 2).y : i.mapToItem(stage, i.width / 2, 0).x
  }
  // The drawer a panel opens in.
  function spill(name) { return ({ dashboard: dashboard, launcher: finder, session: power, tools: pod ? null : tools, controls: c.controls === "sidebar" ? sidebar : null })[name] ?? popout }
  readonly property bool loose: panel !== "" && spill(panel) === popout
  function open(name, item, air) {
    if (name === "dashboard" && !Cfg.o.dashboard.enabled) return
    airy = !!air; beside = false; deep = !air && name === "dashboard" && chatTab
    const s = spill(name)
    let i = item ?? homes[name] ?? null
    if (i && !i.visible && !shrunk) i = null
    if (s === popout) popout.part = name
    stage.forceActiveFocus()
    if (name === "controls") Notifs.popups = []     // they are listed in there
    held = air && panel ? stretch : 0
    panel = name                       // first, since it unfolds a small island
    if (s === popout || pod) s.at = i ? middle(i) : len / 2
  }
  readonly property real spare: len - 160         // room for the workspace overview
  function close() { panel = ""; mode = ""; soft = false; airy = false; beside = false; deep = false; held = 0 }

  // ---- following the pointer ----
  property bool airy: false            // opened by pointing, so it closes when the pointer leaves
  property bool pinned: false          // a hidden bar that was dragged out
  property bool nearBar: false
  property bool lured: false           // a hidden bar the pointer called out: it stays until the pointer has left the shell
  property bool beside: false          // the power menu stands next to the sidebar
  property bool deep: false            // a tray submenu or the AI chat is in use: it has the keyboard and stays until it is clicked away
  readonly property bool chatTab: aiTab && Cfg.o.dash === "ai"
  property bool nearLevels: false
  property bool pointed: false         // the pointer is on a bar icon that has something to show
  onNearBarChanged: if (!nearBar) peek.restart()
  readonly property bool points: pod ? c.islandHover : c.hover      // opening by pointing is the user's choice, for each of the two
  property var from: null              // the bar icon a panel was opened from by pointing
  readonly property bool lively: points && !(pod && notices.open)      // the island does one thing at a time
  readonly property bool trayHover: Cfg.o.tray.popouts && points
  function point(name, item) { if (!lively || (panel && !airy) || (pod && pulling)) return; pointed = true; drift.stop(); if (panel !== name || from !== item) { from = item; open(name, item, true) } else if (loose) popout.at = middle(item) }
  function pointTray(i, item) { if (!trayHover || (panel && !airy) || deep || (pod && pulling) || owns(hover.point.position.x, hover.point.position.y)) return; pointed = true; drift.stop(); trayMenu(i, item, true) }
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
  function widget(x, y) { return rowAt(vertical ? y : x, 4) }
  // The same for a place along the bar, with `room` around the widgets.
  function rowAt(p, room) { return [row0, row1, row2].some((r) => r.any && p >= (vertical ? r.y : r.x) - room && p <= (vertical ? r.y + r.height : r.x + r.width) + room) }
  function unpoint() { if (spot) return; pointed = false; if (airy && (loose || panel === "tray")) drift.restart() }
  Timer { id: drift; interval: win.pod ? 300 : 60; onTriggered: if (win.airy && !win.deep && (win.loose || win.panel === "tray") && !win.pointed) win.close() }
  // Resting on the clock or the live island opens the dashboard. It waits a moment, as you cross it to reach the rest.
  Timer { id: dwell; interval: 220; onTriggered: if (win.lively && (!win.panel || win.airy) && win.nearBar && Cfg.o.dashboard.enabled && Cfg.o.dashboard.showOnHover) win.open("dashboard", null, true) }
  function overHeart(x, y) {
    const h = homes.heart ?? homes.dashboard
    if (!h?.visible) return false
    const at = h.mapToItem(stage, 0, 0), p = vertical ? y - at.y : x - at.x
    return p >= 0 && p <= (vertical ? h.height : h.width)
  }
  // Frame drawers that open by pointing and never cover the screen: opened by a shortcut they stay until you have pointed at
  // them, and then go when the pointer does.
  function glance(name) { return ringed && points && (name === "dashboard" ? Cfg.o.dashboard.enabled && Cfg.o.dashboard.showOnHover : name === "tools" && Cfg.o.drawers.toolsHover) }
  function track() { follow(hover.hovered, hover.point.position.x, hover.point.position.y) }
  function follow(on, x, y) {
    nearBar = on && dist(edge, x, y) <= inset(edge) && (!pod || (vertical ? y >= isle.y && y <= isle.y + isle.height : x >= isle.x && x <= isle.x + isle.width))
    if (nearBar) lured = true
    else if (!on) lured = false
    if (pod) followIsle(on, x, y)
    else followFrame(on, x, y)
  }
  function followFrame(on, x, y) {
    if (!on) { spot = null; pointed = false; nearLevels = false; wanted = ""; if (airy && !deep) close(); return }
    const D = Cfg.o.drawers, onSide = sidebar.depth > 0 && dist(drawerEdge, x, y) <= inset(drawerEdge) + sidebar.depth
    nearLevels = lively && panel !== "tools" && !onSide && (D.levelsHover || levels.open) && levels.within(x, y)
    if (!lively || deep) return
    if (panel && !airy) { if (glance(panel) && spill(panel).within(x, y, panel === "tools")) airy = true; return }
    const mine = owns(x, y), s = nearBar && !mine ? spotAt(x, y) : null
    let at = ""
    if (mine) at = panel
    else if (!s && !(nearBar && pointed)) {
      // On the bar's own edge a closed drawer leaves the widgets alone, except the clock.
      const free = (n) => !shares(n) || !loose && dist(edge, x, y) <= 3 && (!widget(x, y) || n === "dashboard" && overHeart(x, y))
      if (glance("dashboard") && dashboard.within(x, y) && free("dashboard")) at = "dashboard"
      else if (glance("tools") && tools.within(x, y, true) && free("tools")) at = "tools"
      else if (D.sidebarHover && c.controls === "sidebar" && (panel === "controls" ? sidebar.within(x, y) : !nearBar && dist(drawerEdge, x, y) <= rim && y <= Math.max(200, notices.y + notices.height + rim))) at = "controls"
      else if (D.launcherHover && finder.within(x, y) && free("launcher")) at = "launcher"
    }
    wanted = at && at !== shut && panel !== at && shares(at) ? at : ""
    if (wanted) { look(null); if (!linger.running) linger.restart(); return }
    linger.stop()
    if (at && at !== shut) { spot = null; pointed = false; drift.stop(); if (panel !== at) open(at, null, at !== "launcher"); return }
    look(s)
    if (!airy) return
    if (!loose) close()
    else if (nearBar) { if (!pointed && !drift.running) drift.restart() }
    else if (popout.within(x, y)) drift.stop()
    else close()
  }
  // A drawer on the bar's own edge and the bar's icons want the same strip of the screen. Whichever is open keeps it until the
  // pointer leaves, and the drawer opens only after a short rest on the edge, or reaching for an icon would set it off.
  property string wanted: ""
  function shares(name) { return ringed && spill(name).edge === edge && spill(name) !== popout }
  function owns(x, y) { return airy && (panel === "dashboard" || panel === "tools") && panel !== shut && shares(panel) && spill(panel).within(x, y, panel === "tools") }
  Timer { id: linger; interval: 220; onTriggered: { const n = win.wanted; win.wanted = ""; if (n && win.lively && (!win.panel || win.airy)) win.open(n, null, n !== "launcher") } }
  function followIsle(on, x, y) {
    const wantDwell = Cfg.o.dashboard.enabled && Cfg.o.dashboard.showOnHover && nearBar && lively && panel !== "dashboard" && overHeart(x, y)
    if (wantDwell) { if (!dwell.running) dwell.start() } else dwell.stop()
    if (!lively || pulling || deep && panel === "dashboard") return
    nearLevels = on && levels.open && levels.holds(x, y)
    if (panel && !airy) { if (on && panel === "dashboard" && dashboard.holds(x, y, 0)) airy = true; return }
    if (!on) { spot = null; pointed = false; if (airy) close(); return }
    look(nearBar ? spotAt(x, y) : null)
    if (!airy) return
    if (!loose) { if (!spill(panel).holds(x, y) && !nearBar) close(); return }
    if (!nearBar && popout.holds(x, y)) drift.stop()
    else if (!nearBar) close()
    else if (!pointed && !drift.running) drift.restart()
  }

  // ---- dragging ----
  // A drag that starts on the frame, or on an empty part of an open drawer, pulls drawers out and pushes them back. What it
  // may move depends on where it started (`grab`), and it acts while the button is still down.
  property bool pulling: false
  property var grab: ({})
  property string shut: ""             // pushed back by this drag, so pointing leaves it alone until the button is up
  function press(x, y, inside) {
    const out = dist(drawerEdge, x, y), edges = ["top", "bottom", "left", "right"]
    const onFrame = ringed && edges.some((e) => dist(e, x, y) <= inset(e))
    if (!inside && !onFrame && panel && !passive) { close(); return }
    shut = ""
    grab = { x: x, y: y, bar: !inside && dist(edge, x, y) <= inset(edge), rim: out <= inset(drawerEdge), side: sidebar.depth > 0 && out <= inset(drawerEdge) + sidebar.depth,
      power: ringed && power.within(x, y, false, true), dash: ringed ? dashboard.within(x, y, false, true) : inside && panel === "dashboard", finder: ringed && finder.within(x, y, false, true) }
    pulling = true
  }
  function release() { if (!pulling) return; pulling = false; shut = ""; if (pod) track() }
  function pull(x, y) {
    if (!pulling) return
    follow(true, x, y)
    const D = Cfg.o.drawers, far = Cfg.o.dashboard.dragThreshold, put = (n) => { if (panel !== n) open(n, null) }
    const drop = (n) => { shut = n; if (panel === n) close() }
    const d = dist(edge, x, y) - dist(edge, grab.x, grab.y), dy = y - grab.y
    if (pod) {
      if (grab.bar && d > far) put("dashboard")
      else if ((grab.bar || grab.dash) && d < -far && panel === "dashboard") close()
      return
    }
    if (c.hide && grab.bar && Math.abs(d) > D.barDrag) pinned = d > 0
    if (grab.dash && dashboard.spans(x, y)) { if (dy > far) { shut = ""; put("dashboard") } else if (dy < -far) drop("dashboard") }
    if (grab.finder && !D.launcherHover && finder.spans(x, y)) { if (dy < -D.launcherDrag) put("launcher"); else if (dy > D.launcherDrag) drop("launcher") }

    // The power menu and the sidebar share an edge and can stand side by side.
    const inward = dist(drawerEdge, x, y) - dist(drawerEdge, grab.x, grab.y), mid = grab.power && power.spans(x, y)
    if (panel !== "controls") {
      if (mid && inward > D.powerDrag) put("session")
      else if (mid && inward < -D.powerDrag) drop("session")
      if (grab.rim && inward > D.sidebarDrag && (!mid || power.grow >= 1 && c.controls === "sidebar")) { const both = panel === "session" && c.controls === "sidebar"; put("controls"); beside = both }
    } else if (sidebar.open) {
      if (mid && dist(drawerEdge, x, y) > inset(drawerEdge) + sidebar.depth && Math.abs(inward) > D.powerDrag) beside = inward > 0
      if (grab.side && inward < -D.sidebarDrag) { if (beside) { beside = false; airy = false; panel = "session"; grab = Object.assign({}, grab, { power: false }) } else drop("controls") }      // one of them per drag
    }
  }
  // Scrolling on the bar: volume on its first half, brightness on the other.
  function scroll(at, d) { if (at < len / 2) Sys.setVolume(Sys.volume + d * Cfg.o.sound.step / 100); else Bright.step(d * 0.05, screen?.name) }

  // The levels show for a moment when they change.
  property bool showLevels: false
  readonly property bool tells: Cfg.o.island.flash && c.start.concat(c.center, c.end).includes("island")      // the live island shows them inside
  function popLevels() { if (pod && (panel || tells || notices.open) || !Cfg.o.sound.osd || settle.running || Hyprland.focusedMonitor?.name !== screen?.name) return; showLevels = true; fade.restart() }
  Timer { id: settle; interval: 2500; running: true }      // ignore the first readings after login
  Timer { id: fade; interval: 1800; onTriggered: win.showLevels = false }
  Connections { target: Sys; function onVolumeChanged() { win.popLevels() } function onMutedChanged() { win.popLevels() } }
  Connections { target: Bright; function onShown(v) { win.popLevels() } }

  Connections { target: Sys; function onLockedChanged() { if (Sys.locked && win.panel) win.close() } }
  Connections { target: Cfg; function onChanged(k) { if (k === "dash" && win.panel === "dashboard") win.deep = win.chatTab; if (k === "dashboard.enabled" && !Cfg.o.dashboard.enabled && win.panel === "dashboard") win.close() } }

  // `soft` panels leave the keyboard and the rest of the screen alone: notifications, and files being dragged.
  property bool soft: false
  readonly property bool passive: !deep && (soft || airy || glance(panel))

  // Notifications grow out of the bar. Toasts.qml shows them wherever it can't.
  readonly property bool covered: hyprMonitor?.activeWorkspace?.hasFullscreen ?? false
  readonly property bool host: Cfg.o.notif.island && !covered && (ringed || !panel || airy) && (Notifs.on === screen?.name || !Notifs.on)
  onCoveredChanged: if (covered && panel) close()
  onHostChanged: Notifs.claim(screen?.name, host)
  Component.onDestruction: Notifs.claim(screen?.name, false)
  Connections {
    target: Notifs
    function onPopupsChanged() {
      if (win.pod && win.airy && win.host && Notifs.popups.length) win.close()      // make room
      Notifs.claim(win.screen?.name, win.host)      // again, in case another bar let go of it
    }
  }

  WlrLayershell.namespace: "akari-bar"
  WlrLayershell.layer: WlrLayer.Top
  // It never changes during a drag: Hyprland would stop reporting the pointer until the button is up.
  readonly property int wantKeys: panel && !passive ? WlrKeyboardFocus.Exclusive : airy && pod ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
  property int keys: WlrKeyboardFocus.None
  onWantKeysChanged: if (!pulling) keys = wantKeys
  onPullingChanged: if (!pulling) keys = wantKeys
  WlrLayershell.keyboardFocus: keys
  exclusionMode: ExclusionMode.Ignore
  anchors { top: true; bottom: true; left: true; right: true }
  color: "transparent"
  mask: Region {
    // All of the screen while a panel covers it, and during a drag: over an empty workspace Hyprland stops reporting a
    // pointer that has left the surface, even with its button down.
    readonly property bool all: win.pulling || win.panel !== "" && !win.passive
    width: all ? win.width : 0; height: all ? win.height : 0
    Region { x: dashboard.maskArea.x; y: dashboard.maskArea.y; width: dashboard.maskArea.width; height: dashboard.maskArea.height }
    Region { x: finder.maskArea.x; y: finder.maskArea.y; width: finder.maskArea.width; height: finder.maskArea.height }
    Region { x: power.maskArea.x; y: power.maskArea.y; width: power.maskArea.width; height: power.maskArea.height }
    Region { x: levels.maskArea.x; y: levels.maskArea.y; width: levels.maskArea.width; height: levels.maskArea.height }
    Region { x: sidebar.maskArea.x; y: sidebar.maskArea.y; width: sidebar.maskArea.width; height: sidebar.maskArea.height }
    Region { x: tools.maskArea.x; y: tools.maskArea.y; width: tools.maskArea.width; height: tools.maskArea.height }
    Region { x: notices.maskArea.x; y: notices.maskArea.y; width: notices.maskArea.width; height: notices.maskArea.height }
    Region { x: popout.maskArea.x; y: popout.maskArea.y; width: popout.maskArea.width; height: popout.maskArea.height }
    // The frame itself listens for the pointer.
    Region { width: win.ringed ? win.width : 0; height: win.rim }
    Region { y: win.height - win.rim; width: win.ringed ? win.width : 0; height: win.rim }
    Region { width: win.rim; height: win.ringed ? win.height : 0 }
    Region { x: win.width - win.rim; width: win.rim; height: win.ringed ? win.height : 0 }
    Region { x: slab.x; y: slab.y; width: win.away ? 0 : slab.width; height: win.away ? 0 : slab.height }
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

  // The music visualiser. Hyprland stacks windows of a layer in the order they appear, so it waits until the bar's is there,
  // or it could end up behind it.
  property bool landed: false
  onBackingWindowVisibleChanged: if (!backingWindowVisible) landed = false
  Timer { interval: 500; running: win.backingWindowVisible && !win.landed; onTriggered: win.landed = true }
  LazyLoader {
    active: win.landed && win.c.wave && (Media.player?.isPlaying ?? false) && !Sys.game && !Sys.locked && !win.covered && !win.away && !win.busy && !win.shrunk && win.fuse < (win.form ? 0.05 : 2)
    BarWave { screen: win.screen; bar: win }
  }

  // An edge strip that brings a hidden bar back.
  Item {
    id: sill
    readonly property int s: win.c.hide ? 3 : 0
    x: win.edge === "right" ? win.width - s : 0; y: win.edge === "bottom" ? win.height - s : 0
    width: win.vertical ? s : win.width; height: win.vertical ? win.height : s
  }
  // The frame, and with a panel open the rest of the screen: a press there closes the panel.
  MouseArea {
    id: rims
    anchors.fill: parent
    onPressed: (e) => win.press(e.x, e.y, false)
    onPositionChanged: (e) => win.pull(e.x, e.y)
    onReleased: win.release()
    onCanceled: win.release()
    onWheel: (e) => { if (win.dist(win.edge, e.x, e.y) <= win.inset(win.edge)) win.scroll(win.vertical ? e.y : e.x, e.angleDelta.y > 0 ? 1 : -1) }
  }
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

    // Where the three rows of widgets start along the bar, and where the bar itself starts and how long it is.
    readonly property var plan: {
      const L = win.len, a = win.shrunk ? 0 : row0.len, b = row1.len, c = win.shrunk ? 0 : row2.len
      const g = win.ringed || win.shrunk ? 0 : win.c.space, g0 = a && b ? g : 0, g1 = b && c || a && c ? g : 0, room = L - win.m * 2
      const own = Math.min(room, Math.max(a + b + c + g0 + g1, win.ringed || win.shrunk ? 0 : room * win.c.length / 100))
      if (win.ringed) return { own: own, at: [0, Math.max(a + 8, Math.min((L - b) / 2, L - c - 8 - b)), L - c], bg: [0, L] }
      const w = Math.max(own, win.stretch), x = win.c.place === "center" ? (L - w) / 2 : win.c.place === "start" ? win.m : L - win.m - w
      return { own: own, at: [x, Math.max(x + a + g0, Math.min(x + (w - b) / 2, x + w - c - b - (b && c ? g : 0))), x + w - c], bg: [x, w] }
    }

    // The bar's own place. Liquid.qml draws it.
    Item {
      id: slab
      readonly property var b: stage.plan.bg
      readonly property real cross: win.far ? win.across - win.m - win.thick : win.m
      x: win.vertical ? cross : b[0]; y: win.vertical ? b[0] : cross
      width: win.vertical ? win.thick : b[1]; height: win.vertical ? b[1] : win.thick
      Behavior on x { Move { base: 480 } }
      Behavior on y { Move { base: 480 } }
      Behavior on width { Move { base: 480 } }
      Behavior on height { Move { base: 480 } }
    }
    readonly property var drops: [dashboard, finder, power, levels, sidebar, tools, notices, popout]
    Loader { anchors.fill: parent; sourceComponent: win.form ? formed : liquid }
    Lamp { id: lantern; bar: win }
    Component { id: liquid; Liquid { bar: win; drops: stage.drops; glower: lantern } }
    Component { id: formed; Formed { bar: win; drops: stage.drops; glower: lantern } }
    // The drawers.
    Spill { id: popout; bar: win; edge: win.edge; align: "at"; open: win.loose }
    Spill { id: dashboard; bar: win; part: "dashboard"; edge: win.pod ? win.edge : "top"; reach: 854; open: win.panel === "dashboard" }
    Spill { id: finder; bar: win; part: "launcher"; edge: win.pod ? win.edge : "bottom"; reach: 630; open: win.panel === "launcher" }
    Spill { id: power; bar: win; part: "session"; edge: win.drawerEdge; align: win.pod ? "at" : "mid"; push: win.pod ? 0 : sidebar.depth; reach: 496; open: win.panel === "session" || win.beside }
    Spill { id: levels; bar: win; part: "levels"; edge: win.drawerEdge; push: win.pod ? 0 : sidebar.depth + power.depth; open: !win.covered && !(win.pod && (win.panel || notices.open)) && (win.showLevels || win.nearLevels) }
    Spill { id: sidebar; bar: win; part: "controls"; edge: win.drawerEdge; align: win.pod ? "at" : "fill"; open: win.panel === "controls" && win.c.controls === "sidebar" }
    Spill { id: tools; bar: win; part: "tools"; edge: "bottom"; align: win.flipped ? "start" : "end"; reach: 432; open: win.ringed && win.panel === "tools" }
    Spill { id: notices; bar: win; part: "notices"; push: !win.pod && popout.edge === edge && popout.x < x + width && popout.x + popout.width > x ? popout.depth : 0; edge: win.pod ? win.edge : Cfg.o.notif.pos.startsWith("top") ? "top" : "bottom"; align: win.pod ? "mid" : (Cfg.o.notif.pos.endsWith("left") !== win.flipped) ? "start" : "end"; open: win.host && Notifs.popups.length > 0 }

    // Widgets, on top of everything so the drawers can grow behind them.
    component Mods: Item {
      id: mods
      property int i
      property var names: []
      readonly property bool gone: (i !== 1 && win.shrunk)
      readonly property real len: names.length ? (win.vertical ? grid.implicitHeight : grid.implicitWidth) + (any ? pad * 2 : 0) : 0
      readonly property bool any: (win.vertical ? grid.implicitHeight : grid.implicitWidth) > 0
      readonly property int pad: win.pod && !win.form && i === 1 && Cfg.o.bar.start.concat(Cfg.o.bar.end).length ? 2 : 6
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
        spacing: win.c.air
        Repeater { model: mods.names; Mod { required property string modelData; name: modelData; bar: win } }
      }
    }
    // Files dragged over the bar land on the shelf.
    DropArea {
      x: win.vertical ? slab.x : 0; y: win.vertical ? 0 : slab.y; width: win.vertical ? win.t : win.width; height: win.vertical ? win.height : win.t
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
