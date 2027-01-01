import QtQuick
import qs.core
import qs.ui
// A row to choose one device of several: a round icon, a name, and a tick on the one in use. With `many` you can tick several.
SetBox {
  id: root
  property string icon
  property string name
  property bool on: false
  property bool many: false
  tap: true; label: name; implicitHeight: 64
  Accessible.role: many ? Accessible.CheckBox : Accessible.RadioButton; Accessible.checked: on
  Rectangle {
    id: disc
    x: 20; width: 40; height: 40; radius: 20; anchors.verticalCenter: parent.verticalCenter; color: root.on ? Theme.accent : Theme.secondC
    Behavior on color { ColorAnimation { duration: Theme.ms(300) } }
    Icon { anchors.centerIn: parent; name: root.icon; on: root.on; size: 24; color: root.on ? Theme.ink : Theme.secondInk }
  }
  Say { anchors { left: disc.right; right: tick.left; margins: 12; verticalCenter: parent.verticalCenter } text: root.name }
  Icon { id: tick; anchors { right: parent.right; rightMargin: 20; verticalCenter: parent.verticalCenter } name: "check"; size: 24; color: Theme.accent; opacity: root.on ? 1 : 0; visible: !root.many; Behavior on opacity { Ease {} } }
  Icon { anchors.centerIn: tick; visible: root.many; name: root.on ? "check_box" : "check_box_outline_blank"; on: root.on; size: 24; color: root.on ? Theme.accent : Theme.dim }
}
