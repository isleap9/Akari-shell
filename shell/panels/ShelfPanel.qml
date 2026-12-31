import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.core
import qs.services
import qs.ui
// The file shelf: drop files in, drag them out, or open them.
Item {
  id: root
  required property var bar
  implicitWidth: 460; implicitHeight: 74 + (Shelf.count ? Math.min(2, Math.ceil(Shelf.count / 4)) * 116 : 130) + 16
  RowLayout {
    id: head
    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 16 }
    Txt { Layout.fillWidth: true; Layout.leftMargin: 6; text: "Shelf"; step: 4; weight: Font.Bold }
    Btn { visible: Shelf.count > 0; icon: "content_copy"; Accessible.name: "Copy all"; onClicked: { Sys.sh("printf %s " + Sys.q(Shelf.files.join("\r\n")) + " | wl-copy --type text/uri-list"); root.bar.close() } }
    Btn { visible: Shelf.count > 0; icon: "clear_all"; Accessible.name: "Empty the shelf"; onClicked: Shelf.clear() }
  }
  DropArea { id: da; anchors.fill: parent; keys: ["text/uri-list"]; onDropped: (d) => { Shelf.take(d.urls); d.accept(Qt.CopyAction) } onContainsDragChanged: if (!containsDrag && root.bar.soft) late.restart(); else late.stop() }
  Timer { id: late; interval: 1400; onTriggered: if (root.bar.soft && !Shelf.lifting) root.bar.close() }
  Rectangle {
    visible: !Shelf.count
    anchors { fill: parent; topMargin: 70; margins: 16 }
    radius: 22; color: da.containsDrag ? Theme.primaryC : Theme.card
    Behavior on color { ColorAnimation { duration: Theme.ms(180) } }
    Column { anchors.centerIn: parent; spacing: 8; Icon { anchors.horizontalCenter: parent.horizontalCenter; name: "inventory_2"; size: 34; color: Theme.dim } Txt { text: "Drop files here, drag them out later"; color: Theme.dim } }
  }
  GridView {
    visible: Shelf.count > 0
    anchors { fill: parent; topMargin: 70; margins: 12 }
    cellWidth: Math.floor(width / 4); cellHeight: 116; clip: true; model: ScriptModel { values: Shelf.files }
    delegate: Item {
      id: f
      required property string modelData
      width: GridView.view.cellWidth; height: 116
      Drag.active: lift.active; Drag.dragType: Drag.Automatic; Drag.supportedActions: Qt.CopyAction | Qt.MoveAction
      Drag.mimeData: ({ "text/uri-list": modelData + "\r\n" })
      Drag.onDragStarted: { Shelf.lifting = true; root.bar.soft = true }
      Drag.onDragFinished: { Shelf.lifting = false; root.bar.close() }
      DragHandler { id: lift; target: null }
      ClippingRectangle {
        id: plate
        anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 4 }
        width: 78; height: 78; radius: fh.hovered ? 28 : 20; color: Theme.secondC
        Behavior on radius { Move { base: 260 } }
        Image { anchors.fill: parent; visible: Shelf.pic(f.modelData); source: visible ? f.modelData : ""; asynchronous: true; fillMode: Image.PreserveAspectCrop; sourceSize.width: 160 }
        Icon { anchors.centerIn: parent; visible: !Shelf.pic(f.modelData); name: Shelf.icon(f.modelData); size: 34; on: true; color: Theme.secondInk }
      }
      Txt { anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 6 } horizontalAlignment: Text.AlignHCenter; elide: Text.ElideMiddle; text: Shelf.name(f.modelData); step: -3 }
      HoverHandler { id: fh; cursorShape: Qt.OpenHandCursor }
      TapHandler { onDoubleTapped: { Qt.openUrlExternally(f.modelData); root.bar.close() } }
      Btn { visible: fh.hovered; h: 26; icon: "close"; Accessible.name: "Remove from the shelf"; anchors { right: plate.right; top: plate.top; margins: -4 } onClicked: Shelf.drop(f.modelData) }
    }
  }
}
