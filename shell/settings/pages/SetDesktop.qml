import QtQuick
import QtQuick.Layouts
import qs.desktop
import qs.settings.pieces
// Settings > Desktop widgets: arrange them and add more.
ColumnLayout {
  spacing: 2
  SetRow { first: true; last: true; icon: "drag_pan"; title: "Arrange"; hint: "Or right click the wallpaper"; SetTap { toggle: true; on: Desk.edit; tone: Desk.edit ? "filled" : "tonal"; icon: Desk.edit ? "check" : "edit"; size: 20; text: Desk.edit ? "Done" : "Arrange widgets"; onClicked: Desk.edit = !Desk.edit } }
  SetHead { text: "Add a widget" }
  Flow {
    Layout.fillWidth: true; spacing: 8
    Repeater { model: Desk.kinds; SetTap { required property var modelData; tone: "tonal"; toggle: true; icon: modelData[2]; size: 20; pad: 10; text: modelData[1]; label: "Add " + modelData[1]; onClicked: { Desk.add(modelData[0]); Desk.edit = true } } }
  }
}
