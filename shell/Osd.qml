import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

// Volume level, shown briefly on the opposite side from the bar.
PanelWindow {
  id: win
  property bool on: false
  readonly property bool low: Cfg.o.bar.edge !== "bottom"
  WlrLayershell.namespace: "akari-osd"
  WlrLayershell.layer: WlrLayer.Overlay
  exclusionMode: ExclusionMode.Ignore
  anchors { bottom: low; top: !low }
  implicitWidth: 320; implicitHeight: 130
  visible: on || box.opacity > 0
  color: "transparent"
  mask: Region {}
  Connections {
    target: Sys
    function onVolumeChanged() { win.pop() }
    function onMutedChanged() { win.pop() }
  }
  // The live island and the frame show levels themselves.
  readonly property bool framed: ["frame", "island"].includes(Cfg.o.bar.style) && Cfg.o.bar.join && !(Hyprland.focusedWorkspace?.hasFullscreen ?? false) && Quickshell.screens.some((s) => s.name === Hyprland.focusedMonitor?.name && Sys.shows(Cfg.o.bar.screens, s))
  readonly property bool island: Cfg.o.island.flash && !Cfg.o.bar.hide && Cfg.o.bar.start.concat(Cfg.o.bar.center, Cfg.o.bar.end).includes("island") && !(Hyprland.focusedWorkspace?.hasFullscreen ?? false)
  property bool sun: false          // showing brightness instead of volume
  property real level: 0
  Connections { target: Bright; function onShown(v) { win.level = v; win.pop(); win.sun = true } }
  Timer { id: arm; interval: 2500; running: true }     // ignore the first readings after login
  Timer { id: hide; interval: 1300; onTriggered: win.on = false }
  function pop() { if (!Cfg.o.sound.osd || arm.running || island || framed) return; sun = false; on = true; hide.restart() }
  Rectangle {
    id: box
    anchors.horizontalCenter: parent.horizontalCenter
    y: win.low ? (win.on ? 40 : 70) : (win.on ? 40 : 10)
    width: 316; height: 64; radius: 32; color: Theme.glass
    opacity: win.on ? 1 : 0
    Behavior on y { Move { base: 340 } }
    Behavior on opacity { NumberAnimation { duration: Theme.ms(180) } }
    Slide { x: 12; anchors.verticalCenter: parent.verticalCenter; width: 232; h: 36; icon: win.sun ? "brightness_medium" : Sys.volumeIcon; to: win.sun ? 1 : Sys.maxVolume; value: win.sun ? win.level : Sys.muted ? 0 : Sys.volume }
    Txt { anchors { right: parent.right; rightMargin: 20; verticalCenter: parent.verticalCenter } text: Math.round((win.sun ? win.level : Sys.volume) * 100) + "%"; weight: Font.Bold; step: -1 }
  }
}
