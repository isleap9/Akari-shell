import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.core
import qs.services
import qs.ui

// Wallpaper, drawn by the shell so no extra daemon is needed.
PanelWindow {
  id: win
  WlrLayershell.namespace: "akari-wallpaper"
  WlrLayershell.layer: WlrLayer.Background
  exclusionMode: ExclusionMode.Ignore
  anchors { top: true; bottom: true; left: true; right: true }
  color: Theme.bg
  readonly property string path: Walls.of(screen?.name ?? "")
  readonly property string ahead: Cfg.ready ? Walls.stillOf(path) : ""
  property string shown       // the picture, or a frame of the video. The old one stays until a new video has its frame
  onAheadChanged: if (ahead) shown = ahead
  property Item front: a
  onShownChanged: swap()
  Component.onCompleted: { if (ahead) shown = ahead; swap(); Qt.callLater(tidyDesk) }
  // A picture still fading in shows the old one underneath, so the next has to wait for it. Otherwise the background flashes through.
  property bool late: false
  function swap() {
    if (front.moving) { late = true; return }
    const back = front === a ? b : a, src = shown ? "file://" + shown : ""
    if (src && front.src === src) { back.src = ""; return }      // back to what is on screen before the other one had loaded
    const same = back.src === src
    back.src = src
    if (!src) front = back
    else if (same) back.come()      // the picture from before is still loaded, so its status won't change again
  }
  // The visualiser and lyrics are one widget now: fold any old separate Lyrics item into the visualiser.
  function tidyDesk() {
    if (!Cfg.ready) return
    const items = Desk.items
    const at = items.findIndex((i) => i.t === "lyrics")
    if (at < 0) return
    const hasWave = items.some((i) => i.t === "wave")
    const next = items.filter((i) => i.t !== "lyrics")
    if (!hasWave) next.push(Object.assign({}, items[at], { t: "wave" }))
    Cfg.set("desk.items", next)
  }
  Connections { target: Cfg; function onChanged(k) { if (k === "" || k === "desk.items") Qt.callLater(win.tidyDesk) } }
  // ---- sliding ----
  // Each workspace shows another part of the picture (`wall.slide`), which is wider than the screen for that. Past the last part
  // it goes back the way it came, so the next workspace is never more than one step away.
  readonly property bool slides: Cfg.ready && Cfg.o.wall.slide && Cfg.o.wall.fit === "crop"
  readonly property int stops: Math.max(2, Cfg.o.bar.minSpaces)
  readonly property real stride: slides ? Math.round(width * Math.min(Cfg.o.wall.slideBy, 25 / (stops - 1)) / 100) : 0
  readonly property int spare: slides ? 12 : 0      // for the bounce
  readonly property int space: ws?.id ?? 1
  property int part: 0
  onSpaceChanged: findPart()
  onStopsChanged: findPart()
  function findPart() { if (space < 1) return; const k = (space - 1) % (2 * (stops - 1)); part = k < stops ? k : 2 * (stops - 1) - k }
  readonly property real slid: -spare - stride * part      // where it is going
  Item {
    id: pan
    property bool settled: false      // not while the shell starts
    width: win.width + win.stride * (win.stops - 1) + win.spare * 2; height: win.height
    x: win.slid
    Behavior on x { enabled: pan.settled && !Sys.game; Move { base: 620 } }
    Timer { interval: 1500; running: true; onTriggered: pan.settled = true }
    Pic { id: a }
    Pic { id: b }
    // A video on top of its own still frame.
    Loader {
      z: 1; anchors.fill: parent
      active: Walls.isVideo(win.path)
      source: "VideoWall.qml"
      onLoaded: { item.path = Qt.binding(() => win.path); item.play = Qt.binding(() => win.play) }
    }
  }
  component Pic: Item {
    id: pic
    readonly property alias img: img
    property string src
    property real t: 1
    readonly property alias moving: grow.running
    anchors.fill: parent
    z: win.front === this ? 1 : 0
    readonly property string kind: Cfg.o.wall.anim
    function come() { if (img.status !== Image.Ready || win.front === pic) return; win.front = pic; if (kind !== "none") grow.restart(); else t = 1 }
    opacity: kind === "fade" ? t : 1
    transform: Translate { x: pic.kind === "slide" ? (1 - pic.t) * pic.width : 0 }
    layer.enabled: kind === "circle" && t < 1
    layer.effect: MultiEffect { maskEnabled: true; maskSource: mask; maskThresholdMin: 0.5; maskSpreadAtMin: 0.02 }
    Image {
      id: img
      anchors.fill: parent
      source: pic.src; asynchronous: true; cache: false; smooth: true
      sourceSize: Cfg.o.wall.fit === "crop" || Cfg.o.wall.fit === "fit" ? Qt.size(pan.width * win.devicePixelRatio, pan.height * win.devicePixelRatio) : undefined
      fillMode: ({ crop: Image.PreserveAspectCrop, fit: Image.PreserveAspectFit, pad: Image.Pad, tile: Image.Tile })[Cfg.o.wall.fit]
      onStatusChanged: pic.come()
    }
    Item {
      id: mask
      anchors.fill: parent; layer.enabled: true; visible: false
      Rectangle { anchors.centerIn: parent; width: pic.t * Math.hypot(pic.width, pic.height); height: width; radius: width / 2 }
    }
    NumberAnimation { id: grow; target: pic; property: "t"; from: 0; to: 1; duration: Theme.ms(900); easing.type: Easing.InOutCubic; onFinished: if (win.late) { win.late = false; Qt.callLater(win.swap) } }
  }
  readonly property var ws: Hyprland.monitorFor(screen)?.activeWorkspace ?? null
  readonly property bool play: !Sys.game && !Sys.locked && !(ws?.hasFullscreen ?? false) && !(Cfg.o.wall.rest && (ws?.toplevels.values.length ?? 0) > 0)

  // ---- rain and snow ----
  Loader {
    z: 1; anchors.fill: parent
    active: Cfg.ready && Cfg.o.wall.sky !== "off"
    sourceComponent: DeskSky { calm: win.visible && !Sys.game && !Sys.locked && (win.ws?.toplevels.values.length ?? 0) === 0 }
  }

  // ---- visualiser ----
  // Like Caelestia, it is part of the wallpaper, not a box in the widget grid: full screen, under the frame.
  property rect clockAt
  readonly property var visItem: Desk.items.find((i) => i.t === "wave") ?? Desk.items.find((i) => i.t === "lyrics") ?? null
  DeskVis {
    id: vis
    anchors.fill: parent
    z: 1
    barScale: Desk.wavePreview > 0 ? Desk.wavePreview : win.visItem?.s ?? 2.8
    visible: desk.on && win.visItem !== null
  }

  // ---- widgets ----
  Item {
    id: desk
    z: 2
    anchors { fill: parent; margins: 24; topMargin: 24 + gap("top"); bottomMargin: 24 + gap("bottom"); leftMargin: 24 + gap("left"); rightMargin: 24 + gap("right") }
    function gap(e) { return Cfg.o.bar.edge === e ? Cfg.o.bar.size : 0 }
    readonly property bool on: Cfg.ready && Cfg.o.desk.on && Sys.shows(Cfg.o.desk.screens, win.screen)
    // ---- grid ----
    Canvas {
      id: gridView
      anchors.fill: parent
      visible: Desk.edit && Cfg.o.desk.grid
      property real cell: Math.max(10, Cfg.o.desk.gridSize || 40)
      property color weak: Theme.tint(Theme.fg, 0.10)
      property color strong: Theme.tint(Theme.fg, 0.20)
      onCellChanged: requestPaint()
      onWeakChanged: requestPaint()
      onStrongChanged: requestPaint()
      onWidthChanged: requestPaint()
      onHeightChanged: requestPaint()
      onVisibleChanged: if (visible) requestPaint()
      onPaint: {
        const ctx = getContext("2d")
        ctx.clearRect(0, 0, width, height)
        const step = Math.max(10, cell || 40)
        const pencil = (i, c) => { ctx.strokeStyle = c; ctx.lineWidth = 1; ctx.beginPath(); ctx.moveTo(i + 0.5, 0); ctx.lineTo(i + 0.5, height); ctx.stroke() }
        const row = (i, c) => { ctx.strokeStyle = c; ctx.lineWidth = 1; ctx.beginPath(); ctx.moveTo(0, i + 0.5); ctx.lineTo(width, i + 0.5); ctx.stroke() }
        for (let i = 0, k = 0; i <= width; i += step, k++) pencil(i, k % 4 === 0 ? strong : weak)
        for (let i = 0, k = 0; i <= height; i += step, k++) row(i, k % 4 === 0 ? strong : weak)
      }
    }
    // From back to front: the clock, the people on the wallpaper (`desk.behind`), the lyrics, every other widget.
    Loader {
      z: 1; x: -desk.x + pan.x; y: -desk.y; width: pan.width; height: pan.height
      active: desk.on && Depth.on && Cfg.o.wall.fit === "crop"
      sourceComponent: DeskFront { picture: win.front.img; path: win.front.src.replace("file://", ""); ready: !win.front.moving && !Desk.edit && !Walls.isVideo(win.path); clock: Qt.rect(win.clockAt.x + desk.x - win.slid, win.clockAt.y + desk.y, win.clockAt.width, win.clockAt.height) }
    }
    DeskLyrics { z: 2; x: -desk.x; y: -desk.y; width: win.width; height: win.height; vis: vis; visible: vis.visible }
    Repeater { model: ScriptModel { values: desk.on ? Desk.items.filter((i) => i.t !== "lyrics") : []; objectProp: "id" } DeskItem { required property var modelData; d: Desk.items.find((i) => i.id === modelData.id) ?? modelData; backdrop: win.front; drift: pan.x; z: d.t === "clock" ? 0 : 3
      readonly property rect at: Qt.rect(x, y, width, height)
      onAtChanged: if (d.t === "clock") win.clockAt = at
    } }
  }
  MouseArea { anchors.fill: parent; z: 1; acceptedButtons: Qt.RightButton; onClicked: if (desk.on) Desk.edit = !Desk.edit }
  Rectangle {
    z: 3; visible: Desk.edit && desk.on
    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 90 }
    width: tools.implicitWidth + 32; height: tools.implicitHeight + 32; radius: 32; color: Theme.bg
    Column {
      id: tools
      anchors.centerIn: parent; spacing: 12
      Txt { anchors.horizontalCenter: parent.horizontalCenter; text: "Drag widgets to move them, and pull the corner to resize"; color: Theme.dim; step: -1 }
      Grid { columns: 5; spacing: 6; Repeater { model: Desk.kinds; Btn { required property var modelData; icon: modelData[2]; text: modelData[1]; onClicked: Desk.add(modelData[0]) } } }
      Row {
        anchors.horizontalCenter: parent.horizontalCenter; spacing: 8
        Btn { icon: Cfg.o.desk.grid ? "grid_on" : "grid_off"; text: "Grid"; on: Cfg.o.desk.grid; onClicked: Cfg.toggle("desk.grid") }
        Btn { on: true; icon: "check"; text: "Done"; onClicked: Desk.edit = false }
      }
    }
  }
}
