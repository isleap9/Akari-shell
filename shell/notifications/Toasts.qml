import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.services
import qs.ui

// Notification popups, and the volume level when it changes.
PanelWindow {
  id: win
  readonly property bool atTop: Cfg.o.notif.pos.startsWith("top")
  readonly property bool atLeft: Cfg.o.notif.pos.endsWith("left")
  WlrLayershell.namespace: "akari-toasts"
  WlrLayershell.layer: WlrLayer.Overlay
  anchors { top: atTop; bottom: !atTop; left: atLeft; right: !atLeft }
  margins { top: Theme.gap; bottom: Theme.gap; left: Theme.gap; right: Theme.gap }
  implicitWidth: Cfg.o.notif.width
  implicitHeight: Math.max(1, list.contentHeight)
  visible: (Notifs.popups.length > 0 && !Notifs.inIsland) || closing.running
  color: "transparent"
  Timer { id: closing; interval: Theme.ms(400) }
  Connections { target: Notifs; function onPopupsChanged() { if (!Notifs.popups.length && !Notifs.inIsland) closing.restart() } }
  ListView {
    id: list
    anchors.fill: parent
    spacing: 8; interactive: false
    verticalLayoutDirection: win.atTop ? ListView.TopToBottom : ListView.BottomToTop
    model: ScriptModel { values: Notifs.inIsland ? [] : Notifs.popups }
    delegate: Notif {
      id: card
      required property var modelData
      n: modelData; popup: true
      width: ListView.view.width
      onClosed: Notifs.hide(modelData)
      HoverHandler { id: hov }
      Timer { running: !hov.hovered && !card.critical; interval: Cfg.o.notif.time * 1000; onTriggered: Notifs.hide(card.modelData) }
    }
    add: Transition { Move { property: "x"; from: (win.atLeft ? -1 : 1) * win.width } NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.ms(180) } }
    remove: Transition { NumberAnimation { property: "x"; to: (win.atLeft ? -1 : 1) * win.width; duration: Theme.ms(260); easing.type: Easing.InCubic } }
    displaced: Transition { Move { property: "y" } NumberAnimation { properties: "x"; to: 0; duration: Theme.ms(260); easing.type: Easing.OutCubic } NumberAnimation { property: "opacity"; to: 1; duration: Theme.ms(120) } }
  }
}
