import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
// Settings > Wallpapers: every picture and video in the folder.
ColumnLayout {
  id: root
  spacing: 8
  Component.onCompleted: Walls.scan()
  RowLayout {
    Layout.alignment: Qt.AlignHCenter; Layout.bottomMargin: 12; spacing: 8
    SetWide { icon: "photo_library"; text: "Open folder"; onClicked: Sys.sh("xdg-open " + Sys.q(Walls.dir)) }
    SetWide { icon: "shuffle"; text: "Random"; enabled: Walls.files.length > 1; onClicked: { const o = Walls.files.filter((f) => f !== Cfg.o.wall.path); Cfg.set("wall.path", o[Math.floor(Math.random() * o.length)]) } }
  }
  SetEmpty { visible: !Walls.files.length; first: true; last: true; icon: "hide_image"; text: "No pictures in " + Cfg.o.wall.dir + " yet" }
  GridView {
    id: gv
    readonly property int across: width > 560 ? 4 : 3
    Layout.fillWidth: true; Layout.leftMargin: -8; Layout.rightMargin: -8; Layout.preferredHeight: Math.min(4, Math.ceil(count / across)) * cellHeight
    visible: count > 0; clip: true; model: Walls.files; boundsBehavior: Flickable.StopAtBounds
    cellWidth: Math.floor(width / across); cellHeight: cellWidth + 20
    activeFocusOnTab: true
    Accessible.role: Accessible.List; Accessible.name: "Wallpapers"
    onActiveFocusChanged: if (activeFocus && currentIndex < 0) currentIndex = Math.max(0, model.indexOf(Cfg.o.wall.path))
    Keys.onReturnPressed: Cfg.set("wall.path", model[currentIndex])
    Keys.onSpacePressed: Cfg.set("wall.path", model[currentIndex])
    currentIndex: -1
    delegate: Item {
      id: im
      required property string modelData
      required property int index
      readonly property bool here: Cfg.o.wall.path === modelData
      readonly property string name: modelData.split("/").pop()
      width: gv.cellWidth; height: gv.cellHeight
      Accessible.role: Accessible.ListItem; Accessible.name: name; Accessible.selected: here
      ClippingRectangle {
        id: face
        x: 8; width: parent.width - 16; height: width; radius: wm.pressed ? 12 : im.here ? Theme.radius : Math.min(20, Theme.radius); color: Theme.card
        Behavior on radius { Ease {} }
        Icon { anchors.centerIn: parent; visible: pic.status !== Image.Ready; name: Walls.isVideo(im.modelData) ? "movie" : "image"; on: true; size: 40; color: Theme.dim }
        Image { id: pic; anchors.fill: parent; source: Walls.isVideo(im.modelData) ? "" : "file://" + im.modelData; asynchronous: true; fillMode: Image.PreserveAspectCrop; sourceSize.width: 360; opacity: status === Image.Ready ? 1 : 0; Behavior on opacity { Ease {} } }
        Rectangle { anchors.fill: parent; color: Theme.fg; opacity: wm.containsMouse ? 0.08 : 0; Behavior on opacity { Ease {} } }
      }
      Rectangle { x: face.x; width: face.width; height: width; radius: face.radius; color: "transparent"; border.color: Theme.accent; border.width: im.here ? 3 : gv.activeFocus && gv.currentIndex === im.index ? 2 : 0 }
      Rectangle { visible: im.here; x: face.x + face.width - 36; y: 8; width: 28; height: 28; radius: 14; color: Theme.accent; Icon { anchors.centerIn: parent; name: "check"; size: 20; color: Theme.ink } }
      Say { anchors { top: face.bottom; topMargin: 6; left: face.left; right: face.right } horizontalAlignment: Text.AlignHCenter; elide: Text.ElideMiddle; text: im.name; pt: 11; weight: Font.Medium; color: Theme.dim }
      MouseArea { id: wm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Cfg.set("wall.path", im.modelData) }
    }
  }
}
