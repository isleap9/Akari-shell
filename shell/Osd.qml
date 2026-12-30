import QtQuick
import Quickshell
import Quickshell.Wayland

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
  Timer { id: arm; interval: 2500; running: true }     // ignore the first readings after login
  Timer { id: hide; interval: 1300; onTriggered: win.on = false }
  function pop() { if (!Cfg.o.sound.osd || arm.running) return; on = true; hide.restart() }
  Rectangle {
    id: box
    anchors.horizontalCenter: parent.horizontalCenter
    y: win.low ? (win.on ? 40 : 70) : (win.on ? 40 : 10)
    width: 316; height: 64; radius: 32; color: Theme.bg
    opacity: win.on ? 1 : 0
    Behavior on y { Move { base: 340 } }
    Behavior on opacity { NumberAnimation { duration: Theme.ms(180) } }
    Slide { x: 12; anchors.verticalCenter: parent.verticalCenter; width: 232; h: 36; icon: Sys.volumeIcon; to: Sys.maxVolume; value: Sys.muted ? 0 : Sys.volume }
    Txt { anchors { right: parent.right; rightMargin: 20; verticalCenter: parent.verticalCenter } text: Math.round(Sys.volume * 100) + "%"; weight: Font.Bold; step: -1 }
  }
}
