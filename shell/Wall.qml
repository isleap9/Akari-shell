import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland

// Wallpaper, drawn by the shell so no extra daemon is needed.
PanelWindow {
  id: win
  WlrLayershell.namespace: "akari-wallpaper"
  WlrLayershell.layer: WlrLayer.Background
  exclusionMode: ExclusionMode.Ignore
  anchors { top: true; bottom: true; left: true; right: true }
  color: Theme.bg
  readonly property string path: Cfg.o.wall.path
  property Item front: a
  onPathChanged: swap()
  Component.onCompleted: swap()
  function swap() { const back = front === a ? b : a; back.src = path ? "file://" + path : ""; if (!path) front = back }
  component Pic: Item {
    id: pic
    property string src
    property real t: 1
    anchors.fill: parent
    z: win.front === this ? 1 : 0
    readonly property string kind: Cfg.o.wall.anim
    opacity: kind === "fade" ? t : 1
    transform: Translate { x: pic.kind === "slide" ? (1 - pic.t) * pic.width : 0 }
    layer.enabled: kind === "circle" && t < 1
    layer.effect: MultiEffect { maskEnabled: true; maskSource: mask; maskThresholdMin: 0.5; maskSpreadAtMin: 0.02 }
    Image {
      anchors.fill: parent
      source: pic.src; asynchronous: true; cache: false; smooth: true
      sourceSize: Cfg.o.wall.fit === "crop" || Cfg.o.wall.fit === "fit" ? Qt.size(win.width * win.devicePixelRatio, win.height * win.devicePixelRatio) : undefined
      fillMode: ({ crop: Image.PreserveAspectCrop, fit: Image.PreserveAspectFit, pad: Image.Pad, tile: Image.Tile })[Cfg.o.wall.fit]
      onStatusChanged: if (status === Image.Ready && win.front !== pic) { win.front = pic; if (pic.kind !== "none") grow.restart(); else pic.t = 1 }
    }
    Item {
      id: mask
      anchors.fill: parent; layer.enabled: true; visible: false
      Rectangle { anchors.centerIn: parent; width: pic.t * Math.hypot(pic.width, pic.height); height: width; radius: width / 2 }
    }
    NumberAnimation { id: grow; target: pic; property: "t"; from: 0; to: 1; duration: Theme.ms(900); easing.type: Easing.InOutCubic }
  }
  Pic { id: a }
  Pic { id: b }
  Loader {
    active: Cfg.ready && Cfg.o.desk.on && Sys.shows(Cfg.o.desk.screens, win.screen)
    z: 2
    readonly property string p: Cfg.o.desk.pos
    readonly property int edge: 72
    x: p.includes("left") ? edge : p.includes("right") ? win.width - width - edge : (win.width - width) / 2
    y: p.startsWith("top") ? edge + 20 : p.startsWith("bottom") ? win.height - height - edge : (win.height - height) / 2
    Behavior on x { Move { base: 500 } }
    Behavior on y { Move { base: 500 } }
    sourceComponent: DeskClock {}
  }
}
