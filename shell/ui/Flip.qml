import QtQuick
import qs.core
// The frame's switch: a big thumb with a cross or a tick.
Rectangle {
  id: root
  property bool on: false
  property bool held: false       // the row around it is pressed
  signal toggled()
  implicitWidth: 51; implicitHeight: 30; radius: 15; color: on ? Theme.accent : Theme.ctl
  Accessible.role: Accessible.CheckBox; Accessible.checked: on
  Behavior on color { ColorAnimation { duration: Theme.ms(200) } }
  Rectangle {
    width: m.pressed || root.held ? 31 : 26; height: 26; radius: 13; anchors.verticalCenter: parent.verticalCenter
    x: root.on ? root.width - width - 2 : 2; color: root.on ? Theme.ink : Theme.line
    Behavior on x { Move { base: 300 } }
    Behavior on width { Move { base: 300 } }
    Behavior on color { ColorAnimation { duration: Theme.ms(200) } }
    Icon { anchors.centerIn: parent; name: root.on ? "check" : "close"; size: 18; color: root.on ? Theme.accent : Theme.ctl }
  }
  MouseArea { id: m; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.toggled() }
}
