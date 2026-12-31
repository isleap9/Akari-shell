import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

// The bar and the panel that grows out of it. One bar, seven shapes:
//   live (three pieces, the middle one is the live island), frame (runs around the whole screen), hug (full, with curved
//   corners), full, floating, split and island. All of them are the same three segments, so switching shape or edge just
//   animates where the segments sit.
// Panels open in one of three ways: `merges` (the piece you pressed grows into the panel), `flush` (the panel pours out
// of the bar's edge) or floating next to the bar, when Settings > Bar > "Panels grow out of the bar" is off.
PanelWindow {
  id: win
  readonly property var c: Cfg.o.bar
  readonly property string style: c.style
  readonly property string edge: c.edge
  readonly property bool vertical: edge === "left" || edge === "right"
  readonly property bool far: edge === "bottom" || edge === "right"
  readonly property int t: c.size
  readonly property bool flat: style === "full" || style === "hug" || style === "frame"
  readonly property int rim: style === "frame" ? c.rim : 0      // the frame's thickness on the other three edges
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
    if (!panel) {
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
  readonly property bool merges: style === "island" || cells || (vertical && c.tall && !rim)
  // Room in the middle that doesn't run into the side pieces.
  readonly property bool overBar: cells && !vertical && content.name === "launcher"      // the search takes the island's place
  readonly property real spare: cells && !vertical ? len - 2 * Math.max(stage.plan.bg[0][1], stage.plan.bg[2][1]) - 2 * m - 24 : len - 160
  readonly property bool flush: c.join && !merges && (flat || style === "floating")
  function close() { panel = ""; mode = ""; soft = false; box.shut() }

  Connections { target: Sys; function onLockedChanged() { if (Sys.locked && win.panel) win.close() } }

  // `soft` panels leave the keyboard and the rest of the screen alone: notifications, and files being dragged.
  property bool soft: false
  readonly property bool passive: soft || panel === "notice"

  // Notifications on the live island. Toasts.qml shows them wherever the island can't.
  readonly property bool covered: hyprMonitor?.activeWorkspace?.hasFullscreen ?? false
  readonly property bool greets: style === "live" && cells && Cfg.o.notif.island && !covered && !c.hide && (c.start.concat(c.center, c.end)).includes("island")
  readonly property bool host: greets && (!panel || panel === "notice") && (Notifs.on === screen?.name || !Notifs.on)
  onHostChanged: Notifs.claim(screen?.name, host)
  Component.onDestruction: Notifs.claim(screen?.name, false)
  Connections {
    target: Notifs
    function onPopupsChanged() {
      if (Notifs.popups.length && win.host && !win.panel) win.open("notice", null)
      else if (!Notifs.popups.length && win.panel === "notice") win.close()
    }
  }

  WlrLayershell.namespace: "akari-bar"
  WlrLayershell.layer: WlrLayer.Top
  WlrLayershell.keyboardFocus: panel && !passive ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
  exclusionMode: ExclusionMode.Ignore
  anchors { top: true; bottom: true; left: true; right: true }
  color: "transparent"
  mask: Region {
    width: win.panel && !win.passive ? win.width : 0; height: win.panel && !win.passive ? win.height : 0
    Region { x: box.x; y: box.y; width: win.panel ? box.width : 0; height: win.panel ? box.height : 0 }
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
  MouseArea { anchors.fill: parent; enabled: win.panel && !win.passive; onClicked: win.close() }
  Timer { id: peek; interval: 500 }
  HoverHandler { id: hover; onHoveredChanged: if (!hovered) peek.restart() }

  Item {
    id: stage
    anchors.fill: parent
    focus: true
    Keys.onEscapePressed: win.close()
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
    // Every background is in here and fades as one, so overlaps don't show and text on top stays solid.
    Item {
    id: back
    anchors.fill: parent
    layer.enabled: Theme.opacity < 1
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
        function inset(e) { return win.edge === e ? win.t : win.rim }
        size: win.c.radius; turn: modelData
        x: r ? win.width - size - inset("right") : inset("left"); y: b ? win.height - size - inset("bottom") : inset("top")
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

    // The panel.
    Rectangle {
      id: box
      property bool snap: false
      property real anchor: 0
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
      onWChanged: if (win.panel) place()
      onHChanged: if (win.panel) place()
      onLeadChanged: if (win.panel) place()
      onHomeChanged: if (win.panel && attach) place()
      color: "transparent"
      border.width: Cfg.o.look.border && !attach && !win.flush ? 1 : 0; border.color: Theme.faint
      clip: true
      opacity: win.panel ? 1 : 0
      visible: opacity > 0
      Behavior on opacity { NumberAnimation { duration: Theme.ms(win.panel ? 60 : win.flush ? 420 : 300); easing.type: Easing.InQuint } }
      Behavior on x { enabled: !box.snap; Move { base: 440 } }
      Behavior on y { enabled: !box.snap; Move { base: 440 } }
      Behavior on width { enabled: !box.snap; Move { base: 440 } }
      Behavior on height { enabled: !box.snap; Move { base: 440 } }
      Behavior on radius { enabled: !box.snap; NumberAnimation { duration: Theme.ms(300) } }
      MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onWheel: (e) => e.accepted = true }
      PanelContent {
        id: content
        bar: win
        width: box.attach && !win.vertical ? Math.max(box.w, box.home[1]) : box.w     // use the whole island
        height: box.tall || box.side ? box.height : box.high ? win.height - 2 * win.m - box.lead : box.h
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
      readonly property bool gone: (i !== 1 && win.shrunk) || (i === 1 && win.overBar && win.panel === "launcher")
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
