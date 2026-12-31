import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

// The bar and the panel that grows out of it. One bar, five shapes:
//   hug (full, with curved corners), full, floating, split and island. All of them are the same three segments,
//   so switching shape or edge just animates where the segments sit.
PanelWindow {
  id: win
  readonly property var c: Cfg.o.bar
  readonly property string style: c.style
  readonly property string edge: c.edge
  readonly property bool vertical: edge === "left" || edge === "right"
  readonly property bool far: edge === "bottom" || edge === "right"
  readonly property int t: c.size
  readonly property bool flat: style === "full" || style === "hug"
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
  readonly property bool away: c.hide && !hovering && !peek.running
  signal settings()

  function dispatch(lua, plain) { Hyprland.dispatch(Hyprland.usingLua ? lua : plain) }
  property string mode: ""             // what the launcher starts in: clipboard, emoji or nothing
  function launch(m) { const same = panel === "launcher" && mode === m; if (panel === "launcher") { panel = ""; content.name = "" } if (same) { box.shut(); return } mode = m; open("launcher", null) }
  // The dashboard, on one of its tabs: today, perf or media.
  function dash(tab, item) { if (panel === "calendar" && Cfg.o.dash === tab) { close(); return } if (tab) Cfg.set("dash", tab); if (panel !== "calendar") open("calendar", item) }
  function toggle(name, item) { panel === name ? close() : open(name, item) }
  property var trayItem: null          // whose menu the "tray" panel shows
  function trayMenu(i, item) { if (panel === "tray" && trayItem === i) { close(); return } trayItem = i; open("tray", item) }
  function open(name, item) {
    if (name === "overview" && !merges) name = "launcher"      // there the launcher already shows every workspace
    let i = item ?? homes[name] ?? null
    if (i && !i.visible) i = null
    if (!panel) {
      // Start the panel from the widget that was clicked, or the middle segment.
      const from = i ? i.mapToItem(stage, 0, 0) : null
      box.snap = true
      box.x = from ? from.x : seg1.x; box.y = from ? from.y : seg1.y
      box.width = from ? i.width : Math.max(t, seg1.width); box.height = from ? i.height : Math.max(t, seg1.height)
      box.radius = t / 2
      if (name === "controls" && c.controls === "sidebar") { box.width = 440; box.height = height - t - m - 16; box.x = width; box.y = edge === "top" ? t + m + 8 : 8; box.radius = Theme.radius }
      box.snap = false
    }
    if (name === "launcher" && !merges) i = null               // centred, like a search bar
    box.side = name === "controls" && c.controls === "sidebar"
    box.anchor = i ? (vertical ? i.mapToItem(stage, 0, i.height / 2).y : i.mapToItem(stage, i.width / 2, 0).x) : len / 2
    if (name === "controls") Notifs.popups = []     // they are listed in there
    panel = name
    content.name = name
    swap.restart()
    box.place()
  }
  // Whether panels grow out of the bar itself, or float next to it.
  readonly property bool merges: style === "island" || (vertical && c.tall)
  function close() { panel = ""; mode = ""; box.shut() }

  WlrLayershell.namespace: "akari-bar"
  WlrLayershell.layer: WlrLayer.Top
  WlrLayershell.keyboardFocus: panel ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
  exclusionMode: ExclusionMode.Ignore
  anchors { top: true; bottom: true; left: true; right: true }
  color: "transparent"
  mask: Region {
    width: win.panel ? win.width : 0; height: win.panel ? win.height : 0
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
    exclusiveZone: win.c.hide ? 0 : win.t + win.m
    color: "transparent"
    mask: Region {}
  }

  // An edge strip that brings a hidden bar back.
  Item {
    id: sill
    readonly property int s: win.c.hide ? 3 : 0
    x: win.edge === "right" ? win.width - s : 0; y: win.edge === "bottom" ? win.height - s : 0
    width: win.vertical ? s : win.width; height: win.vertical ? win.height : s
  }
  MouseArea { anchors.fill: parent; enabled: win.panel; onClicked: win.close() }
  Timer { id: peek; interval: 500 }
  HoverHandler { id: hover; onHoveredChanged: if (!hovered) peek.restart() }

  Item {
    id: stage
    anchors.fill: parent
    focus: true
    Keys.onEscapePressed: win.close()
    layer.enabled: Theme.opacity < 1
    opacity: Theme.opacity
    property real slide: win.away ? -(win.t + win.m) : 0
    Behavior on slide { Move { base: 360 } }
    transform: Translate { x: win.vertical ? (win.far ? -stage.slide : stage.slide) : 0; y: win.vertical ? 0 : (win.far ? -stage.slide : stage.slide) }

    // Where each segment's background and content sit along the bar.
    readonly property var plan: {
      const L = win.len, m = win.m, gap = 8, merged = win.flat || win.style === "floating"
      const a = win.shrunk ? 0 : row0.len, b = row1.len, c = win.shrunk ? 0 : row2.len
      if (win.style === "island") {
        const x = (L - a - b - c) / 2, o = win.r
        return { at: [x, x + a, x + a + b], bg: [[x, a + b + c], [x, a + b + c], [x, a + b + c]] }
      }
      const mid = Math.max(m + a + gap, Math.min((L - b) / 2, L - m - c - gap - b))
      return { at: [m, mid, L - m - c],
        bg: merged ? [[m, (L - 2 * m) * 0.6], [mid, b], [L * 0.4, L * 0.6 - m]] : [[m, a], [mid, b], [L - m - c, c]] }
    }

    component Seg: Rectangle {
      property int i
      readonly property var b: stage.plan.bg[i]
      readonly property real cross: win.far ? win.across - win.m - win.t : win.m
      x: win.vertical ? cross : b[0]; y: win.vertical ? b[0] : cross
      width: win.vertical ? win.t : b[1]; height: win.vertical ? b[1] : win.t
      radius: win.r; color: Theme.bg
      visible: b[1] > 0
      Behavior on x { Move { base: 480 } }
      Behavior on y { Move { base: 480 } }
      Behavior on width { Move { base: 480 } }
      Behavior on height { Move { base: 480 } }
      Behavior on radius { NumberAnimation { duration: Theme.ms(300) } }
    }
    // Hug: the two curved pieces where the bar meets the sides of the screen.
    Repeater {
      model: 2
      Corner {
        required property int index
        readonly property bool on: win.style === "hug"
        size: on ? win.c.radius : 0; visible: size > 0
        Behavior on size { Move { base: 480 } }
        turn: ({ top: [0, 1], bottom: [3, 2], left: [0, 3], right: [1, 2] })[win.edge][index]
        x: win.vertical ? (win.far ? win.width - win.t - size : win.t) : index ? win.width - size : 0
        y: win.vertical ? (index ? win.height - size : 0) : win.far ? win.height - win.t - size : win.t
      }
    }
    Seg { id: seg0; i: 0 }
    Seg { id: seg1; i: 1 }
    Seg { id: seg2; i: 2 }

    // The panel. On an island (and on side bars that widen) it swallows the bar; elsewhere it sits next to it.
    Rectangle {
      id: box
      property bool snap: false
      property real anchor: 0
      property bool side: false        // quick settings as a full-height sidebar
      readonly property bool attach: !side && win.merges
      readonly property bool tall: attach && win.vertical && win.style !== "island"
      readonly property bool bare: content.name === "launcher" && !win.merges      // the launcher draws its own cards
      readonly property real w: Math.min(content.implicitWidth, win.width - 16)
      readonly property real h: Math.min(content.implicitHeight, win.height - 32)
      readonly property real lead: attach ? win.t : 0      // room for the bar itself
      function place() {
        if (side) {
          const g = 8, top = win.edge === "top" ? win.m + win.t + g : g, low = win.edge === "bottom" ? win.m + win.t + g : g
          width = w; height = win.height - top - low
          x = win.width - w - g - (win.edge === "right" ? win.m + win.t : 0); y = top; radius = Theme.radius
          return
        }
        const near = win.m + (attach ? 0 : win.t + 8)
        const W = win.vertical ? w + lead : attach ? Math.max(w, stage.plan.bg[1][1]) : w
        const H = win.vertical ? (tall ? win.height - 2 * win.m : attach ? Math.max(h, stage.plan.bg[1][1]) : h) : h + lead
        const along = (size) => attach && !tall ? (win.len - size) / 2 : tall ? win.m : Math.max(8, Math.min(anchor - size / 2, win.len - size - 8))
        width = W; height = H
        x = win.vertical ? (win.far ? win.width - near - W : near) : along(W)
        y = win.vertical ? along(H) : (win.far ? win.height - near - H : near)
        radius = tall && win.flat ? 0 : Theme.radius
      }
      function shut() {
        if (side) x = win.width
        else if (attach && !tall) { x = seg1.x; y = seg1.y; width = seg1.width; height = seg1.height; radius = win.r }
        else if (tall) { width = win.t; if (win.far) x = win.width - win.m - win.t }
        else { const s = 0.94; x += width * (1 - s) / 2; y += win.vertical ? height * (1 - s) / 2 : win.far ? height * (1 - s) : 0; width *= s; height *= s }
      }
      onWChanged: if (win.panel) place()
      onHChanged: if (win.panel) place()
      onLeadChanged: if (win.panel) place()
      color: bare ? "transparent" : Theme.bg
      border.width: Cfg.o.look.border && !attach && !bare ? 1 : 0; border.color: Theme.faint
      clip: true
      opacity: win.panel ? 1 : 0
      visible: opacity > 0
      Behavior on opacity { NumberAnimation { duration: Theme.ms(win.panel ? 60 : 260); easing.type: Easing.InQuad } }
      Behavior on x { enabled: !box.snap; Move { base: 440 } }
      Behavior on y { enabled: !box.snap; Move { base: 440 } }
      Behavior on width { enabled: !box.snap; Move { base: 440 } }
      Behavior on height { enabled: !box.snap; Move { base: 440 } }
      Behavior on radius { enabled: !box.snap; NumberAnimation { duration: Theme.ms(300) } }
      MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onWheel: (e) => e.accepted = true }
      PanelContent {
        id: content
        bar: win
        width: box.attach && !win.vertical ? Math.max(box.w, stage.plan.bg[1][1]) : box.w     // use the whole island
        height: box.tall || box.side ? box.height : box.h
        x: win.vertical ? (win.far ? 0 : box.lead) : (box.width - width) / 2
        y: win.vertical ? (box.height - height) / 2 : win.far ? 0 : box.lead
        opacity: win.panel ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.ms(140) } }
        NumberAnimation { id: swap; target: content; property: "rise"; from: 14; to: 0; duration: Theme.ms(380); easing.type: Easing.OutCubic }
      }
    }

    // Widgets, on top of everything so the panel can grow behind them.
    component Mods: Item {
      id: mods
      property int i
      property var names: []
      readonly property bool gone: i !== 1 && win.shrunk
      readonly property real len: names.length ? (win.vertical ? grid.implicitHeight : grid.implicitWidth) + (any ? pad * 2 : 0) : 0
      readonly property bool any: (win.vertical ? grid.implicitHeight : grid.implicitWidth) > 0
      readonly property int pad: win.style === "island" && i === 1 && Cfg.o.bar.start.concat(Cfg.o.bar.end).length ? 2 : 6
      readonly property real at: stage.plan.at[i] + pad
      readonly property real cross: win.far ? win.across - win.m - win.t : win.m
      x: win.vertical ? cross : at; y: win.vertical ? at : cross
      width: win.vertical ? win.t : Math.max(0, len - pad * 2); height: win.vertical ? Math.max(0, len - pad * 2) : win.t
      opacity: gone ? 0 : 1
      visible: opacity > 0
      Behavior on opacity { NumberAnimation { duration: Theme.ms(180) } }
      Behavior on x { Move { base: 480 } }
      Behavior on y { Move { base: 480 } }
      Grid {
        id: grid
        columns: win.vertical ? 1 : 99
        spacing: 4
        Repeater { model: mods.names; Mod { required property string modelData; name: modelData; bar: win } }
      }
    }
    Mods { id: row0; i: 0; names: win.c.start }
    Mods { id: row1; i: 1; names: win.c.center }
    Mods { id: row2; i: 2; names: win.c.end }
  }

  // Window maps need fresh positions after anything moves.
  Connections {
    target: Hyprland
    enabled: win.c.spaces === "maps" || win.c.spaces === "icons" || win.panel === "overview" || win.panel === "launcher"
    function onRawEvent(e) { if (/window|workspace|fullscreen/.test(e.name)) refresh.restart() }
  }
  Timer { id: refresh; interval: 120; onTriggered: Hyprland.refreshToplevels() }
}
