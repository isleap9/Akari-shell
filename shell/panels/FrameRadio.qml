import QtQuick
import QtQuick.Layouts
import qs.core
import qs.ui
// One of a list, with a round mark in front.
Item {
  id: ra
  property string label
  property bool on: false
  signal picked()
  Layout.fillWidth: true; implicitHeight: 20
  Accessible.role: Accessible.RadioButton
  Accessible.name: ra.label
  Accessible.checked: ra.on
  Accessible.onPressAction: ra.picked()
  Rectangle { width: 20; height: 20; radius: 10; color: "transparent"; border.width: 2; border.color: ra.on ? Theme.accent : Theme.dim; Rectangle { anchors.centerIn: parent; width: 8; height: 8; radius: 4; color: Theme.accent; scale: ra.on ? 1 : 0; Behavior on scale { Move { base: 260 } } } }
  Rectangle { x: -8; y: -8; width: 36; height: 36; radius: 18; color: "transparent"; Ripple { area: rm; ink: Theme.accent } }
  Say { x: 32; width: parent.width - 32; anchors.verticalCenter: parent.verticalCenter; text: ra.label }
  MouseArea { id: rm; anchors { fill: parent; margins: -4 } hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ra.picked() }
}
