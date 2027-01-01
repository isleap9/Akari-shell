import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.panels
import qs.services
import qs.ui

// The last screenshot where no bar can show it: over a fullscreen window, or on a screen without one.
Scope {
  id: root
  readonly property bool up: Shots.file !== "" && !Shots.inBar
  onUpChanged: if (!up) gone.restart()
  Timer { id: gone; interval: Theme.ms(400) }
  LazyLoader {
    active: root.up || gone.running
    PanelWindow {
      id: win
      readonly property string pos: Cfg.o.shot.pos
      readonly property bool atTop: pos.startsWith("top")
      readonly property bool atLeft: pos.endsWith("left")
      screen: Shots.screen
      WlrLayershell.namespace: "akari-shot"
      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      exclusionMode: ExclusionMode.Ignore
      anchors { top: atTop; bottom: !atTop; left: atLeft; right: !atLeft }
      margins { top: Theme.gap; bottom: Theme.gap; left: Theme.gap; right: Theme.gap }
      implicitWidth: body.implicitWidth; implicitHeight: body.implicitHeight
      color: "transparent"
      property bool out: false
      Component.onCompleted: out = true
      Rectangle {
        id: card
        width: parent.width; height: parent.height; radius: 28; color: Theme.glass
        x: win.out && root.up ? 0 : (win.atLeft ? -1 : 1) * (width + Theme.gap)
        Behavior on x { Move { base: 400 } }
        FrameShot { id: body; edge: 16 }
      }
    }
  }
}
