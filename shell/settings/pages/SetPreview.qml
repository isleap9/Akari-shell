import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.core
import qs.services
import qs.settings.pieces
import qs.ui
// The top of Wallpaper & style: your wallpaper in the shape of your screen, and the way to change it.
ColumnLayout {
  id: root
  signal go(string id)
  readonly property real ratio: Screen.height ? Screen.width / Screen.height : 16 / 9
  spacing: 16
  ClippingRectangle {
    Layout.alignment: Qt.AlignHCenter
    implicitHeight: Math.min(Math.round(root.width * 0.4), root.width / root.ratio); implicitWidth: Math.round(implicitHeight * root.ratio)
    radius: Math.min(16, Theme.radius); color: Theme.card
    Column { visible: pic.status !== Image.Ready; anchors.centerIn: parent; spacing: 4; Icon { anchors.horizontalCenter: parent.horizontalCenter; name: "hide_image"; size: 48; color: Theme.dim } Say { text: "No wallpaper yet"; pt: 16; color: Theme.dim } }
    // The same picture, fitted the way the desktop does it.
    Image {
      id: pic
      anchors.fill: parent; asynchronous: true; source: Walls.still ? "file://" + Walls.still : ""; sourceSize.width: 900
      fillMode: ({ crop: Image.PreserveAspectCrop, fit: Image.PreserveAspectFit, pad: Image.PreserveAspectFit, tile: Image.Tile })[Cfg.o.wall.fit]
      opacity: status === Image.Ready ? 1 : 0; Behavior on opacity { Ease { slow: true } }
    }
  }
  RowLayout {
    Layout.alignment: Qt.AlignHCenter; Layout.bottomMargin: 2; spacing: 8
    SetWide { icon: "wallpaper"; text: "Wallpapers"; onClicked: root.go("wallpapers") }
    SetWide { icon: "palette"; text: "Colours"; onClicked: root.go("colours") }
  }
}
