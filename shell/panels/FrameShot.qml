import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.core
import qs.services
import qs.ui

// The last screenshot, small: click to edit, drag it into an app, or copy, find or delete it. It goes after a while, but never from under the pointer.
Item {
  id: root
  readonly property bool atTop: Cfg.o.shot.pos.startsWith("top")
  readonly property bool atLeft: Cfg.o.shot.pos.endsWith("left")
  property int edge: 6             // room on the sides that touch the frame
  property string pic: ""          // stays while the drawer closes
  property size full: Qt.size(1, 1)
  readonly property real fit: Math.min(1, 272 / full.width, 180 / full.height)
  readonly property string now: Shots.url
  function look() { if (now) { pic = now; full = Shots.size; done = false } }
  onNowChanged: look()
  property bool done: false        // copied just now
  implicitWidth: box.width + 16 + edge; implicitHeight: box.height + keys.height + 8 + 16 + edge
  Component.onCompleted: { look(); Shots.seen++ }
  Component.onDestruction: { Shots.seen--; if (Shots.holder === root) Shots.holder = null }
  HoverHandler { onHoveredChanged: if (hovered) Shots.holder = root; else if (Shots.holder === root) Shots.holder = null }
  TapHandler { acceptedButtons: Qt.MiddleButton; onTapped: Shots.hide() }

  ClippingRectangle {
    id: box
    x: root.atLeft ? root.edge : 16; y: root.atTop ? root.edge : 16
    width: Math.max(200, Math.round(root.full.width * root.fit)); height: Math.max(64, Math.round(root.full.height * root.fit))
    radius: 18; color: Theme.card
    Image { anchors.centerIn: parent; width: Math.round(root.full.width * root.fit); height: Math.round(root.full.height * root.fit); source: root.pic; sourceSize: Shots.small; asynchronous: true; cache: false; mipmap: true }
    Rectangle { anchors.fill: parent; radius: box.radius; color: "transparent"; border.width: 1; border.color: Theme.tint(Theme.fg, 0.16) }      // or a dark picture can't be told from the drawer
    Item {
      id: grip
      anchors.fill: parent
      Accessible.role: Accessible.Button; Accessible.name: "Edit the screenshot"
      Drag.active: lift.active; Drag.dragType: Drag.Automatic; Drag.supportedActions: Qt.CopyAction
      Drag.mimeData: ({ "text/uri-list": root.pic + "\r\n" })
      Drag.imageSource: root.pic; Drag.imageSourceSize: Qt.size(160, 120)
      Drag.onDragStarted: Shots.lifting = true
      Drag.onDragFinished: (got) => { Shots.lifting = false; if (got !== Qt.IgnoreAction) Shots.hide() }
      DragHandler { id: lift; target: null }
      TapHandler { onTapped: { Shots.edit() } }
      HoverHandler { cursorShape: Qt.OpenHandCursor }
    }
  }
  RowLayout {
    id: keys
    anchors { left: box.left; right: box.right; top: box.bottom; topMargin: 8 }
    spacing: 6; uniformCellSizes: true
    component Key: Pad { Layout.fillWidth: true; tone: "tonal"; size: 20; pad: 7 }
    Key { icon: root.done ? "check" : "content_copy"; Accessible.name: "Copy"; onClicked: { Shots.copy(); root.done = true; back.restart() } }
    Key { icon: "edit"; Accessible.name: "Edit"; onClicked: Shots.edit() }
    Key { icon: "folder_open"; Accessible.name: "Open the folder"; onClicked: Shots.folder() }
    Key { icon: "delete"; fill: Theme.badC; ink: Theme.badInk; Accessible.name: "Delete"; onClicked: Shots.remove() }
  }
  Timer { id: back; interval: 1500; onTriggered: root.done = false }
}
