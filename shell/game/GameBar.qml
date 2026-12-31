import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.core
import qs.services
import qs.ui

// The game overlay: four cards above fullscreen games. It never takes the keyboard.
// Only the open overlay and pinned cards exist; with neither, the overlay window is gone.
Scope {
  id: root
  property bool open: false
  property string dragging: ""
  property var snap: ({})
  property string target: Hyprland.focusedMonitor?.name ?? ""
  readonly property var pins: Cfg.o.gamebar?.pinned ?? []
  readonly property var saved: Cfg.o.gamebar?.at ?? ({})
  readonly property bool alive: open || pins.length > 0
  readonly property var defaults: ({
    perf: { x: 0.04, y: 0.04 },
    mixer: { x: 0.38, y: 0.04 },
    media: { x: 0.04, y: 0.58 },
    capture: { x: 0.38, y: 0.58 }
  })
  readonly property string screenName: target
  function toggle() { if (!open) target = Hyprland.focusedMonitor?.name ?? target; open = !open }
  function close() { open = false }
  function hasPin(id) { return pins.includes(id) }
  function togglePin(id) {
    const next = hasPin(id) ? pins.filter((x) => x !== id) : pins.concat([id])
    Cfg.set("gamebar.pinned", next)
  }
  function pos(id) {
    const p = saved[id]
    return p && typeof p.x === "number" && typeof p.y === "number" ? p : (defaults[id] ?? ({ x: 0, y: 0 }))
  }
  function place(id, nx, ny) {
    const next = Object.assign({}, saved)
    next[id] = { x: Math.round(nx * 10000) / 10000, y: Math.round(ny * 10000) / 10000 }
    Cfg.set("gamebar.at", next)
  }
  function sample() {
    if (!root.alive) return
    const v = Perf.v ?? {}, media = Media.player
    const mixer = (Sys.streams ?? []).slice(0, 3).map((s) => ({
      label: s.properties?.["application.name"] ?? s.name ?? "Audio",
      volume: s.audio?.volume ?? 0,
      muted: !!s.audio?.muted
    }))
    let med = { has: false }
    if (media) med = {
      has: true,
      title: media.trackTitle ?? "",
      artist: media.trackArtist ?? "",
      album: media.trackAlbum ?? "",
      art: media.trackArtUrl ?? "",
      playing: !!media.isPlaying,
      canPrev: !!media.canGoPrevious,
      canPlay: !!media.canTogglePlaying,
      canNext: !!media.canGoNext
    }
    root.snap = {
      perf: { cpu: v.cpu, ctemp: v.ctemp, gpu: v.gpu, gtemp: v.gtemp, gname: v.gname, mem: v.mem, memt: v.memt, vram: v.vram, vramt: v.vramt, down: v.down, up: v.up },
      mixer: mixer,
      media: med,
      capture: { on: Recorder.on, time: Recorder.time }
    }
  }
  onOpenChanged: { if (open) dragging = ""; else if (alive) sample() }
  Timer {
    id: beat
    interval: 1000; repeat: true
    running: root.alive && !root.open
    onRunningChanged: if (running) root.sample()
    onTriggered: root.sample()
  }
  Component { id: perfBody; GamePerf { frozen: !root.open; snap: root.snap } }
  Component { id: mixerBody; GameMixer { frozen: !root.open; snap: root.snap } }
  Component { id: mediaBody; GameMedia { frozen: !root.open; snap: root.snap } }
  Component { id: captureBody; GameCapture { frozen: !root.open; snap: root.snap; screenName: root.screenName; onStarted: root.open = false } }
  LazyLoader {
    id: ld
    active: root.alive
    PanelWindow {
      id: win
      screen: Quickshell.screens.find((s) => s.name === root.target) ?? Quickshell.screens.find((s) => s.name === Sys.mainScreen) ?? Quickshell.screens[0] ?? null
      WlrLayershell.namespace: "gamebar-akari"
      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      exclusionMode: ExclusionMode.Ignore
      anchors { top: true; bottom: true; left: true; right: true }
      color: "transparent"
      mask: Region {
        width: 0; height: 0
        Region { x: 0; y: 0; width: root.open && root.dragging !== "" ? win.width : 0; height: root.open && root.dragging !== "" ? win.height : 0 }
        Region { x: root.open ? perfCard.x : 0; y: root.open ? perfCard.y : 0; width: root.open ? perfCard.width : 0; height: root.open ? perfCard.height : 0 }
        Region { x: root.open ? mixerCard.x : 0; y: root.open ? mixerCard.y : 0; width: root.open ? mixerCard.width : 0; height: root.open ? mixerCard.height : 0 }
        Region { x: root.open ? mediaCard.x : 0; y: root.open ? mediaCard.y : 0; width: root.open ? mediaCard.width : 0; height: root.open ? mediaCard.height : 0 }
        Region { x: root.open ? captureCard.x : 0; y: root.open ? captureCard.y : 0; width: root.open ? captureCard.width : 0; height: root.open ? captureCard.height : 0 }
        Region { x: root.open ? shut.x : 0; y: root.open ? shut.y : 0; width: root.open ? shut.width : 0; height: root.open ? shut.height : 0 }
      }
      Rectangle {
        id: shut
        visible: root.open
        x: win.width - width - 16; y: 16
        width: 40; height: 40; radius: 20
        color: Theme.high
        border.width: 1; border.color: Theme.faint
        z: 20
        Icon { anchors.centerIn: parent; name: "close"; size: 20; color: Theme.fg; on: true }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.open = false }
      }
      GameCard {
        id: perfCard
        cardId: "perf"; title: "Performance"; icon: "monitor_heart"
        pinned: root.hasPin("perf")
        editable: root.open
        visible: root.open || pinned
        normX: root.pos("perf").x; normY: root.pos("perf").y
        onPinToggled: root.togglePin("perf")
        onMoved: (nx, ny) => root.place("perf", nx, ny)
        onDragOn: (on) => root.dragging = on ? "perf" : ""
        Loader { anchors.fill: parent; active: root.open || perfCard.pinned; sourceComponent: perfBody }
      }
      GameCard {
        id: mixerCard
        cardId: "mixer"; title: "App volumes"; icon: "graphic_eq"
        pinned: root.hasPin("mixer")
        editable: root.open
        visible: root.open || pinned
        normX: root.pos("mixer").x; normY: root.pos("mixer").y
        onPinToggled: root.togglePin("mixer")
        onMoved: (nx, ny) => root.place("mixer", nx, ny)
        onDragOn: (on) => root.dragging = on ? "mixer" : ""
        Loader { anchors.fill: parent; active: root.open || mixerCard.pinned; sourceComponent: mixerBody }
      }
      GameCard {
        id: mediaCard
        cardId: "media"; title: "Music"; icon: "music_note"
        pinned: root.hasPin("media")
        editable: root.open
        visible: root.open || pinned
        normX: root.pos("media").x; normY: root.pos("media").y
        onPinToggled: root.togglePin("media")
        onMoved: (nx, ny) => root.place("media", nx, ny)
        onDragOn: (on) => root.dragging = on ? "media" : ""
        Loader { anchors.fill: parent; active: root.open || mediaCard.pinned; sourceComponent: mediaBody }
      }
      GameCard {
        id: captureCard
        cardId: "capture"; title: "Capture"; icon: "videocam"
        pinned: root.hasPin("capture")
        editable: root.open
        visible: root.open || pinned
        normX: root.pos("capture").x; normY: root.pos("capture").y
        onPinToggled: root.togglePin("capture")
        onMoved: (nx, ny) => root.place("capture", nx, ny)
        onDragOn: (on) => root.dragging = on ? "capture" : ""
        Loader { anchors.fill: parent; active: root.open || captureCard.pinned; sourceComponent: captureBody }
      }
    }
  }
}
