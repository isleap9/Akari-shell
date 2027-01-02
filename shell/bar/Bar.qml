import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.core
import qs.services
import qs.ui

// The bar, as part of a frame or as an island, and the panels that grow out of it. Liquid.qml draws the bar and its drawers (Spill.qml)
// as one surface.
// The frame runs around the whole screen and has drawers on every edge: the dashboard at the top, search at the bottom, power,
// levels and the sidebar on the right (or the left when the bar is on the right), notifications and tools in the corners.
// Everything else shares one popout, which glides along the bar and changes shape.
// `bar.shape` says how the frame becomes a bar: along the whole edge, or thin with bulges around the widgets (`segs`). With the
// island (`bar.style`, `afloat`) those bulges let go of the frame and float. What opens over one of them grows out of it.
// Pointing at an edge or a bar icon can open some of them for as long as the pointer stays (`airy`).
PanelWindow {
  id: win
  readonly property var c: Cfg.o.bar
  // What it looks like now: as set, or the look for an empty workspace (`bar.rest`). A form always stays. Windows keep the space
  // of the bar as set, so nothing moves when the bar changes by itself.
  readonly property string rested: calm && !worn && !form && c.rest !== "same" ? c.rest : ""
  readonly property string style: !rested ? c.style : rested === "island" || rested === "pills" ? "island" : "frame"
  readonly property string asked: !rested ? c.shape : rested === "pills" ? "tabs" : rested === "frame" || rested === "island" ? "full" : rested
  readonly property bool empty: c.rest !== "same" && hyprMonitor?.activeWorkspace?.toplevels.values.length === 0
  property bool calm: false
  onEmptyChanged: if (empty) idle.restart(); else { idle.stop(); calm = false }
  Timer { id: idle; interval: 400; onTriggered: win.calm = true }      // passing by an empty workspace changes nothing
  // The edge it is on. Going to another one it sinks into the frame first and then grows out of it there.
  property string edge: "top"
  property bool turning: false
  readonly property string edgeTo: c.edge
  onEdgeToChanged: if (edge === edgeTo) { turn.stop(); turning = false } else if (backingWindowVisible) { close(); turning = true; turn.restart() } else edge = edgeTo
  Timer { id: turn; interval: Theme.ms(400); onTriggered: { win.edge = win.edgeTo; win.turning = false } }
  readonly property bool vertical: edge === "left" || edge === "right"
  readonly property bool far: edge === "bottom" || edge === "right"
  // With the bar on the right, the side drawers and corner ones move to the left so they stay off the bar's side.
  readonly property bool flipped: edge === "right"
  readonly property string drawerEdge: flipped ? "left" : "right"
  readonly property int t: c.size
  // The island: a bulge that has let go of the frame. `lift` goes to 1 as it does, and `base` is how far from the screen's edge
  // it floats. A form keeps what it was put on with (`hold()`) until it has gone.
  readonly property bool afloat: (form ? heldStyle : style) === "island"
  property real lift: afloat ? 1 : 0
  Behavior on lift { Move { base: 480 } }
  readonly property int base: afloat ? rimAt(edge) + c.gap : 0
  // How thick the frame is on an edge. Under the bar it is never thicker than the bar.
  readonly property var sides: {
    const one = (e, own) => Math.min(c.rims ? own : c.rim, e === edge ? t : 999)
    return { top: one("top", c.rimTop), bottom: one("bottom", c.rimBottom), left: one("left", c.rimLeft), right: one("right", c.rimRight) }
  }
  function rimAt(e) { return sides[e] }
  readonly property int thickTo: away ? rimAt(edge) : base + t
  property real thick: thickTo         // how deep the bar reaches. A hidden one goes into the frame
  Behavior on thick { Move { base: 400 } }
  function inset(e) { return edge === e ? thick : rimAt(e) }          // how far the frame reaches in from an edge
  // A generated bar can have a form (see Bars.qml): pieces that take the place of the frame's bar or the island. While something
  // is open on the bar's edge they flow together into the plain shape (`fuse`), so the drawers work the same for every form.
  readonly property var worn: Bars.formOf(c.form)
  readonly property string wornKey: JSON.stringify(worn)
  property var form: null              // the one on screen. Another takes its place once this one has flowed together
  property string formKey: "null"
  readonly property bool leaving: formKey !== wornKey
  property string heldStyle: ""
  property string heldShape: ""
  function hold() { if (formKey === wornKey) { heldStyle = style; heldShape = asked } }
  onStyleChanged: hold()
  onAskedChanged: hold()
  // Coming from a bar without one, the bulges find their place first.
  function reform() { if (formKey === wornKey) ready.stop(); else if (!form) ready.restart(); else if (joined === 1) take() }
  function take() { heldStyle = style; heldShape = asked; form = worn; formKey = wornKey }
  Timer { id: ready; interval: Theme.ms(560); onTriggered: if (!win.form) win.take() }
  onWornKeyChanged: reform()
  Component.onCompleted: take()
  readonly property bool busy: [popout, dashboard, finder, power, levels, sidebar, tools, notices, apps, shot].some((s) => s.open && s.hung)      // something is open on the bar's edge
  property real joined: !form || busy || leaving ? 1 : 0
  onJoinedChanged: reform()
  Behavior on joined { enabled: !!win.form; Move { base: 440 } }
  readonly property real fuse: Math.max(0, Math.min(1, joined))
  readonly property bool walled: !!form && afloat && form.pieces.some((p) => p.edge)
  function drawn(e) { return e !== edge ? rimAt(e) : form ? rimAt(e) + (afloat ? 0 : (thick - rimAt(e)) * fuse) : parted ? rimAt(e) : thick }      // how far the frame is drawn in from an edge
  // The frame's shape on the bar's edge. Unless the bar takes the whole of it, the frame stays thin there and bulges around the
  // widgets: three bulges, which lie on top of each other where a shape has fewer. Going to the full shape they spread over the
  // whole edge first (`whole` to 1), and then the frame itself is as thick as the bar.
  readonly property string shape: { const s = form ? heldShape : asked; return afloat && s === "full" ? "notch" : s }
  readonly property bool cut: shape !== "full"
  property real whole: cut ? 0 : 1
  Behavior on whole { Move { base: 480 } }
  readonly property bool parted: !form && (cut || whole !== 1)
  readonly property var segs: [seg0, seg1, seg2]
  component Seg: Item {
    property int i
    property real from: stage.plan.segs[i][0]
    property real to: stage.plan.segs[i][1]
    Behavior on from { Move { base: 480 } }
    Behavior on to { Move { base: 480 } }
  }
  Seg { id: seg0; i: 0 }
  Seg { id: seg1; i: 1 }
  Seg { id: seg2; i: 2 }
  // Where they are going, each once.
  readonly property var segsTo: stage.plan.segs.filter((s, i, all) => s[1] > s[0] && all.findIndex((o) => o[0] === s[0] && o[1] === s[1]) === i)
  // A stretch of the bar's edge, from `lo` to `hi` deep, as left, top, right, bottom.
  function slice(a, z, lo, hi) { return edge === "top" ? Qt.vector4d(a, lo, z, hi) : edge === "bottom" ? Qt.vector4d(a, height - hi, z, height - lo) : edge === "left" ? Qt.vector4d(lo, a, hi, z) : Qt.vector4d(width - hi, a, width - lo, z) }
  function bulged(p) { return !cut || stage.plan.segs.some((s) => p >= s[0] && p <= s[1]) }
  // How far the frame reaches in from an edge at one point of it.
  function insetAt(e, x, y) { return e === edge && (!bulged(vertical ? y : x) || afloat && dist(e, x, y) < thick - t) ? rimAt(e) : inset(e) }
  // The same for a stretch of the edge: as deep as the bar if that is anywhere over it.
  function under(a, z) { return !cut || segsTo.some((s) => s[0] < z && s[1] > a) }
  function insetOver(e, a, z) { return e === edge && !under(a, z) ? rimAt(e) : inset(e) }
  // The bulge a drawer comes out of: the one it lies under the most.
  function bulgeFor(a, z) { let best = null, most = 0; if (cut) for (const s of segs) { const n = Math.min(z, s.to) - Math.max(a, s.from); if (n > most) { best = s; most = n } } return best }
  readonly property var bits: form ? form.pieces.map(bit) : []
  function bit(p) {
    const row = ({ start: row0, center: row1, end: row2 })[p.on], f = fuse, mix = (a, b) => a + (b - a) * f, foot = thick - t
    const first = Math.min(seg0.from, seg1.from, seg2.from), all = [first, Math.max(seg0.to, seg1.to, seg2.to) - first]
    if (row && !(row.any && row.opacity > 0)) return null
    const base = p.on === "screen" ? [0, len] : row ? [(vertical ? row.y : row.x) - row.pad, row.len * row.opacity] : all
    let a = base[0] + base[1] * p.span[0] - p.grow[0], z = base[0] + base[1] * p.span[1] + p.grow[1], lo = p.edge ? -60 : foot + t * p.cross[0], hi = foot + t * p.cross[1]
    if (p.cut) { const i = (a + z) / 2, j = (lo + hi) / 2; a = mix(a, i); z = mix(z, i); lo = mix(lo, j); hi = mix(hi, j) }
    else { a = mix(a, all[0]); z = mix(z, all[0] + all[1]); lo = mix(lo, walled || !afloat ? -60 : foot); hi = mix(hi, thick) }
    const paint = (role) => { const x = Bars.fill(role), y = Theme.glass, o = (form.opacity ?? Theme.opacity * 100) / 100; return Qt.rgba(mix(x.r, y.r), mix(x.g, y.g), mix(x.b, y.b), mix(o, y.a)) }
    return {
      r: slice(a, z, lo, hi),
      s: Qt.vector4d(mix(p.radius ?? c.radius, afloat ? Math.min(c.radius, t / 2) : c.radius), ["round", "cut", "scoop"].indexOf(p.corner), p.cut ? 1 : 0, mix(p.slant, 0)), a: paint(p.fill), b: paint(p.fade ?? p.fill)
    }
  }
  function dist(e, x, y) { return e === "left" ? x : e === "right" ? width - x : e === "top" ? y : height - y }
  readonly property real melt: 22      // how round the joints between frame and drawers are
  readonly property real len: vertical ? height : width
  readonly property real across: vertical ? width : height
  readonly property var hyprMonitor: Hyprland.monitorFor(screen)

  property string panel: ""
  readonly property var homes: ({})     // which widget owns which panel, for shortcuts
  onPanelChanged: Notifs.listed = panel === "controls"
  readonly property bool shrunk: afloat && !form && c.compact && !nearBar && !panel
  readonly property bool away: turning || c.hide && !pinned && !lured && !loose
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
  function spill(name) { return ({ dashboard: dashboard, launcher: finder, session: power, tools: tools, controls: c.controls === "sidebar" ? sidebar : null })[name] ?? popout }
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
    opener = item ?? null
    panel = name                       // first, since it unfolds a small island
    if (s === popout) s.at = i ? middle(i) : len / 2
  }
  readonly property real spare: len - 160         // room for the workspace overview
  function close() { panel = ""; mode = ""; soft = false; airy = false; beside = false; deep = false }

  // ---- following the pointer ----
  property var opener: null            // the widget or icon it was opened from
  property bool airy: false            // opened by pointing, so it closes when the pointer leaves
  property bool pinned: false          // a hidden bar that was dragged out
  property bool nearBar: false
  property bool lured: false           // a hidden bar the pointer called out: it stays until the pointer has left the shell
  property bool beside: false          // the power menu stands next to the sidebar
  property bool deep: false            // a tray submenu or the AI chat is in use: it has the keyboard and stays until it is clicked away
  readonly property bool chatTab: aiTab && Cfg.o.dash === "ai"
  property bool nearLevels: false
  // The dock is a drawer too. It stands there all the time, or while you point at it, and steps aside for a panel in its place.
  readonly property bool docked: Cfg.o.dock.on && Sys.shows(Cfg.o.dock.screens, screen)
  readonly property string dockEdge: Cfg.o.dock.edge
  property bool nearDock: false
  function seekDock(near) { if (near) { linked.stop(); nearDock = true } else if (nearDock && !linked.running) linked.restart() }
  Timer { id: linked; interval: 300; onTriggered: win.nearDock = false }
  property bool pointed: false         // the pointer is on a bar icon that has something to show
  readonly property bool points: c.hover                            // opening by pointing is the user's choice, for the edges
  readonly property bool barPoints: afloat ? c.islandHover : points  // and for the widgets of an island
  property var from: null              // the bar icon a panel was opened from by pointing
  readonly property bool trayHover: Cfg.o.tray.popouts && barPoints
  function point(name, item) { if (!barPoints || (panel && !airy)) return; pointed = true; drift.stop(); if (panel !== name || from !== item) { from = item; open(name, item, true) } else if (loose) popout.at = middle(item) }
  function pointTray(i, item) { if (!trayHover || (panel && !airy) || deep || owns(hover.point.position.x, hover.point.position.y)) return; pointed = true; drift.stop(); trayMenu(i, item, true) }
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
  Timer { id: drift; interval: 60; onTriggered: if (win.airy && !win.deep && (win.loose || win.panel === "tray") && !win.pointed) win.close() }
  function overHeart(x, y) {
    const h = homes.heart ?? homes.dashboard
    if (!h?.visible) return false
    const at = h.mapToItem(stage, 0, 0), p = vertical ? y - at.y : x - at.x
    return p >= 0 && p <= (vertical ? h.height : h.width)
  }
  // Frame drawers that open by pointing and never cover the screen: opened by a shortcut they stay until you have pointed at
  // them, and then go when the pointer does.
  function glance(name) { return points && (name === "dashboard" ? Cfg.o.dashboard.enabled && Cfg.o.dashboard.showOnHover : name === "tools" && Cfg.o.drawers.toolsHover) }
  function track() { corners.track(hover.hovered, hover.point.position.x, hover.point.position.y); follow(hover.hovered, hover.point.position.x, hover.point.position.y) }
  function follow(on, x, y) {
    nearBar = on && bulged(vertical ? y : x) && dist(edge, x, y) <= inset(edge) && (!afloat || away || dist(edge, x, y) >= thick - t)
    if (nearBar) lured = true
    else if (!on) lured = false
    seekDock(on && docked && Cfg.o.dock.hide && !panel && apps.within(x, y))
    followFrame(on, x, y)
  }
  function followFrame(on, x, y) {
    if (!on || shot.open && shot.holds(x, y, rimAt(shot.edge))) { spot = null;      // pointing at a screenshot opens nothing over it
      pointed = false; nearLevels = false; wanted = ""; if (airy && !deep) close(); return }
    const D = Cfg.o.drawers, onSide = sidebar.depth > 0 && dist(drawerEdge, x, y) <= inset(drawerEdge) + sidebar.depth
    nearLevels = points && panel !== "tools" && !onSide && (D.levelsHover || levels.open) && levels.within(x, y)
    if (!points && !barPoints || deep) return
    if (panel && !airy) { if (glance(panel) && spill(panel).within(x, y, panel === "tools")) airy = true; return }
    const mine = owns(x, y), s = nearBar && !mine ? spotAt(x, y) : null
    let at = ""
    if (mine) at = panel
    else if (!s && !(nearBar && pointed)) {
      // On the bar's own edge a closed drawer leaves the widgets alone, except the clock.
      const free = (n) => !shares(n) || !loose && dist(edge, x, y) <= (afloat ? Math.max(3, rimAt(edge)) : 3) && (afloat || !widget(x, y) || n === "dashboard" && overHeart(x, y))
      if (nearDock && (apps.open || !panel)) at = airy ? panel : ""
      else if (glance("dashboard") && dashboard.within(x, y) && free("dashboard")) at = "dashboard"
      else if (glance("tools") && tools.within(x, y, true) && free("tools")) at = "tools"
      else if (points && D.sidebarHover && c.controls === "sidebar" && (panel === "controls" ? sidebar.within(x, y) : !nearBar && dist(drawerEdge, x, y) <= Math.max(2, rimAt(drawerEdge)) && y <= Math.max(200, notices.y + notices.height + rimAt("bottom")))) at = "controls"
      else if (points && D.launcherHover && finder.within(x, y) && free("launcher")) at = "launcher"
    }
    if (panel !== at && corners.near(x, y, 48)) at = ""      // a hot corner has something else to do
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
  function shares(name) { return spill(name).edge === edge && spill(name) !== popout }
  function owns(x, y) { return airy && (panel === "dashboard" || panel === "tools") && panel !== shut && shares(panel) && spill(panel).within(x, y, panel === "tools") }
  Timer { id: linger; interval: 220; onTriggered: { const n = win.wanted; win.wanted = ""; if (n && win.points && (!win.panel || win.airy)) win.open(n, null, n !== "launcher") } }

  // ---- dragging ----
  // A drag that starts on the frame, or on an empty part of an open drawer, pulls drawers out and pushes them back. What it
  // may move depends on where it started (`grab`), and it acts while the button is still down.
  property bool pulling: false
  property var grab: ({})
  property string shut: ""             // pushed back by this drag, so pointing leaves it alone until the button is up
  function press(x, y, inside) {
    const out = dist(drawerEdge, x, y), edges = ["top", "bottom", "left", "right"]
    const onFrame = edges.some((e) => dist(e, x, y) <= Math.max(2, insetAt(e, x, y)))
    if (!inside && !onFrame && panel && !passive) { close(); return }
    shut = ""
    grab = { x: x, y: y, bar: !inside && dist(edge, x, y) <= insetAt(edge, x, y), rim: out <= Math.max(2, inset(drawerEdge)), side: sidebar.depth > 0 && out <= inset(drawerEdge) + sidebar.depth,
      power: power.within(x, y, false, true), dash: dashboard.within(x, y, false, true), finder: finder.within(x, y, false, true) || apps.edge === "bottom" && apps.holds(x, y, 0) }
    pulling = true
  }
  function release() { if (!pulling) return; pulling = false; shut = "" }
  function pull(x, y) {
    if (!pulling) return
    follow(true, x, y)
    const D = Cfg.o.drawers, far = Cfg.o.dashboard.dragThreshold, put = (n) => { if (panel !== n) open(n, null) }
    const drop = (n) => { shut = n; if (panel === n) close() }
    const d = dist(edge, x, y) - dist(edge, grab.x, grab.y), dy = y - grab.y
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
  function popLevels() { if (afloat && tells || !Cfg.o.sound.osd || settle.running || Hyprland.focusedMonitor?.name !== screen?.name) return; showLevels = true; fade.restart() }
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
  readonly property bool host: Cfg.o.notif.island && !covered && (Notifs.on === screen?.name || !Notifs.on)
  onCoveredChanged: if (covered && panel) close()
  onHostChanged: Notifs.claim(screen?.name, host)
  Component.onDestruction: Notifs.claim(screen?.name, false)
  Connections {
    target: Notifs
    function onPopupsChanged() {
      Notifs.claim(win.screen?.name, win.host)      // again, in case another bar let go of it
    }
  }

  WlrLayershell.namespace: "akari-bar"
  WlrLayershell.layer: WlrLayer.Top
  // It never changes during a drag: Hyprland would stop reporting the pointer until the button is up.
  readonly property int wantKeys: panel && !passive ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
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
    Region { x: apps.maskArea.x; y: apps.maskArea.y; width: apps.maskArea.width; height: apps.maskArea.height }
    Region { x: shot.maskArea.x; y: shot.maskArea.y; width: shot.maskArea.width; height: shot.maskArea.height }
    Region { x: popout.maskArea.x; y: popout.maskArea.y; width: popout.maskArea.width; height: popout.maskArea.height }
    // The frame itself listens for the pointer, also when it is too thin to see.
    Region { width: win.width; height: Math.max(2, win.rimAt("top")) }
    Region { y: win.height - height; width: win.width; height: Math.max(2, win.rimAt("bottom")) }
    Region { width: Math.max(2, win.rimAt("left")); height: win.height }
    Region { x: win.width - width; width: Math.max(2, win.rimAt("right")); height: win.height }
    Region { x: slab.x; y: slab.y; width: win.away || win.cut ? 0 : slab.width; height: win.away || win.cut ? 0 : slab.height }
    // Between the bulges the pointer reaches what is behind the bar.
    component Under: Region {
      property int i
      readonly property var s: stage.plan.segs[i]
      readonly property bool on: win.cut && !win.away
      x: win.vertical ? (win.far ? win.width - win.base - win.t : win.base) : s[0]; y: win.vertical ? s[0] : win.far ? win.height - win.base - win.t : win.base
      width: !on ? 0 : win.vertical ? win.t : s[1] - s[0]; height: !on ? 0 : win.vertical ? s[1] - s[0] : win.t
    }
    Under { i: 0 }
    Under { i: 1 }
    Under { i: 2 }
    Region { item: sill }
  }

  // Reserves the space windows keep clear of.
  PanelWindow {
    screen: win.screen
    WlrLayershell.namespace: "akari-reserve"
    anchors { top: win.edge !== "bottom"; bottom: win.edge !== "top"; left: win.edge !== "right"; right: win.edge !== "left" }
    implicitWidth: 1; implicitHeight: 1
    readonly property bool loose: win.rested ? win.c.style === "island" : win.afloat
    readonly property bool cut: win.rested ? loose || win.c.shape !== "full" : win.cut
    exclusiveZone: win.c.hide && !win.pinned || cut && !win.c.clear ? win.rimAt(win.edge) : (loose ? win.rimAt(win.edge) + win.c.gap : 0) + win.t
    color: "transparent"
    mask: Region {}
  }

  // The same for a dock that is always there, on top of what the edge keeps already.
  LazyLoader {
    active: win.docked && !Cfg.o.dock.hide && apps.wanted
    PanelWindow {
      screen: win.screen
      WlrLayershell.namespace: "akari-reserve"
      anchors { top: win.dockEdge !== "bottom"; bottom: win.dockEdge !== "top"; left: win.dockEdge !== "right"; right: win.dockEdge !== "left" }
      implicitWidth: 1; implicitHeight: 1; exclusiveZone: Cfg.o.dock.size + 18
      color: "transparent"
      mask: Region {}
    }
  }

  // The frame's other three sides.
  Variants {
    model: ["top", "bottom", "left", "right"].filter((e) => e !== win.edge)
    PanelWindow {
      required property string modelData
      screen: win.screen
      WlrLayershell.namespace: "akari-reserve"
      anchors { top: modelData !== "bottom"; bottom: modelData !== "top"; left: modelData !== "right"; right: modelData !== "left" }
      implicitWidth: 1; implicitHeight: 1; exclusiveZone: win.rimAt(modelData)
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
    active: win.landed && win.c.wave && (Media.player?.isPlaying ?? false) && !Sys.game && !Sys.locked && !win.covered && !win.away && !win.busy && !win.shrunk && (win.form ? win.fuse < 0.05 : !win.parted || win.whole === 0)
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
    onWheel: (e) => { if (win.dist(win.edge, e.x, e.y) <= win.insetAt(win.edge, e.x, e.y)) win.scroll(win.vertical ? e.y : e.x, e.angleDelta.y > 0 ? 1 : -1) }
  }
  Corners { id: corners; anchors.fill: parent; z: 10; bar: win }
  HoverHandler { id: hover; onHoveredChanged: win.track(); onPointChanged: win.track() }

  Item {
    id: stage
    anchors.fill: parent
    focus: true
    Keys.onEscapePressed: win.close()

    // Where the three rows of widgets start along the bar, and where the bar itself starts and how long it is.
    readonly property int core: row1.any ? 1 : row0.any ? 0 : 2      // what a shrunk island keeps
    readonly property var plan: {
      const L = win.len, part = (row) => win.shrunk && row.i !== stage.core ? 0 : row.len, a = part(row0), b = part(row1), c = part(row2), shape = win.shape, float = win.afloat
      // A bulge reaches a little past its widgets, for its round corners, and is gone when there are none. On an island it stays
      // off the sides of the frame as well.
      const gap = win.c.gap, out = float ? 4 : 8, A = float ? win.rimAt(win.vertical ? "top" : "left") + gap : 0, Z = L - (float ? win.rimAt(win.vertical ? "bottom" : "right") + gap : 0)
      const around = (p, n) => float ? n ? [p - out, p + n + out] : [p, p] : n ? [p <= 0 ? 0 : p - out, p + n >= L ? L : p + n + out] : [p, p]
      const lo = float ? A + out : A, hi = float ? Z - out : Z, mid = Math.max(lo + a + 8, Math.min((L - b) / 2, hi - c - 8 - b)), all = [A, Z]
      if (shape === "tabs") return { at: [lo, mid, hi - c], segs: [around(lo, a), around(mid, b), around(hi - c, c)] }
      if (shape === "ends") { const s = around(lo, a + b); return { at: [lo, lo + a, hi - c], segs: [s, s, around(hi - c, c)] } }
      if (shape === "notch") {
        const room = win.shrunk ? 0 : win.c.space, h0 = a && b ? room : 0, h1 = b && c || a && c ? room : 0
        const w = Math.min(hi - lo, Math.max(a + b + c + h0 + h1, win.shrunk ? 0 : (hi - lo) * win.c.length / 100)), x = win.c.place === "center" ? (lo + hi - w) / 2 : win.c.place === "start" ? lo : hi - w, s = around(x, w)
        return { at: [x, Math.max(x + a + h0, Math.min(x + (w - b) / 2, x + w - c - b - (b && c ? room : 0))), x + w - c], segs: [s, s, s] }
      }
      return { at: [lo, mid, hi - c], segs: [all, all, all] }
    }

    // The strip the bar is in. Liquid.qml draws it.
    Item {
      id: slab
      x: win.vertical && win.far ? win.width - win.thick : 0; y: !win.vertical && win.far ? win.height - win.thick : 0
      width: win.vertical ? win.thick : win.width; height: win.vertical ? win.height : win.thick
    }
    readonly property var drops: [dashboard, finder, power, levels, sidebar, tools, notices, popout, apps, shot]
    Liquid { anchors.fill: parent; bar: win; drops: stage.drops; glower: lantern }
    Lamp { id: lantern; bar: win }
    // The drawers.
    Spill {
      id: apps
      bar: win; part: "dock"; edge: win.dockEdge
      readonly property bool wanted: win.docked && (Cfg.o.dock.pinned.length > 0 || Cfg.o.dock.running)
      readonly property bool blocked: [popout, dashboard, finder, power, sidebar, tools, notices, shot].some((s) => (s.open || s.grow > 0.3) && s.edge === edge && s.pos < pos + wantLen && s.pos + s.wantLen > pos)
      open: wanted && !win.covered && !blocked && (!Cfg.o.dock.hide || win.nearDock)
    }
    Spill { id: popout; bar: win; edge: win.edge; align: "at"; open: win.loose }
    Spill { id: dashboard; bar: win; part: "dashboard"; edge: "top"; reach: 854; open: win.panel === "dashboard" }
    Spill { id: finder; bar: win; part: "launcher"; edge: "bottom"; reach: 630; open: win.panel === "launcher" }
    Spill { id: power; bar: win; part: "session"; edge: win.drawerEdge; push: sidebar.depth; reach: 496; open: win.panel === "session" || win.beside }
    Spill { id: levels; bar: win; part: "levels"; edge: win.drawerEdge; push: sidebar.depth + power.depth + (apps.edge === edge ? apps.depth : 0); open: !win.covered && (win.showLevels || win.nearLevels) }
    Spill { id: sidebar; bar: win; part: "controls"; edge: win.drawerEdge; align: "fill"; open: win.panel === "controls" && win.c.controls === "sidebar" }
    Spill { id: tools; bar: win; part: "tools"; edge: "bottom"; align: win.flipped ? "start" : "end"; reach: 432; open: win.panel === "tools" }
    Spill { id: notices; bar: win; part: "notices"; push: popout.edge === edge && popout.x < x + width && popout.x + popout.width > x ? popout.depth : 0; edge: Cfg.o.notif.pos.startsWith("top") ? "top" : "bottom"; align: (Cfg.o.notif.pos.endsWith("left") !== win.flipped) ? "start" : "end"; open: win.host && Notifs.popups.length > 0 }

    // The last screenshot. A panel in its place comes first, and it is back after that.
    Spill {
      id: shot
      // Where it goes, at its largest. Its real size is gone while it is away, so that can't tell when there is room again.
      readonly property rect room: Qt.rect(align === "start" ? side("left") : win.width - side("right") - 302, edge === "top" ? inn + push : win.height - inn - push - snug, 302, snug)
      readonly property bool blocked: !Shots.lifting && [popout, dashboard, finder, power, sidebar, tools].some((s) => (s.open || s.grow > 0.3) && s.target.x < room.x + room.width && s.target.x + s.target.width > room.x && s.target.y < room.y + room.height && s.target.y + s.target.height > room.y)
      snug: 260; bar: win; part: "shot"; edge: Cfg.o.shot.pos.startsWith("top") ? "top" : "bottom"; align: Cfg.o.shot.pos.endsWith("left") ? "start" : "end"; push: notices.edge === edge && notices.align === align ? notices.depth : 0
      open: Shots.file !== "" && Shots.inBar && Shots.screen === win.screen && !blocked
    }

    // Widgets, on top of everything so the drawers can grow behind them.
    component Mods: Item {
      id: mods
      property int i
      property var names: []
      readonly property bool gone: win.shrunk && i !== stage.core
      readonly property real len: names.length ? (win.vertical ? grid.implicitHeight : grid.implicitWidth) + (any ? pad * 2 : 0) : 0
      readonly property bool any: (win.vertical ? grid.implicitHeight : grid.implicitWidth) > 0
      readonly property int pad: 6
      readonly property real at: stage.plan.at[i] + pad
      readonly property real cross: win.far ? win.across - win.thick : win.thick - win.t      // slides out with a hiding frame
      x: win.vertical ? cross : at; y: win.vertical ? at : cross
      width: win.vertical ? win.t : Math.max(0, len - pad * 2); height: win.vertical ? Math.max(0, len - pad * 2) : win.t
      opacity: gone ? 0 : 1
      visible: opacity > 0
      Behavior on opacity { NumberAnimation { duration: Theme.ms(180) } }
      // While the bar hides, `thick` moves them already.
      readonly property bool still: win.thick === win.thickTo
      Behavior on x { enabled: !win.vertical || mods.still; Move { base: 480 } }
      Behavior on y { enabled: win.vertical || mods.still; Move { base: 480 } }
      Along {
        id: grid
        vertical: win.vertical
        spacing: win.c.air
        Repeater {
          id: many
          model: mods.names
          Mod {
            required property string modelData
            required property int index
            name: modelData; bar: win
            before: { for (let i = index - 1; i >= 0 && many.count; i--) { const m = many.itemAt(i); if (m?.shown) return m } return null }
          }
        }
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
