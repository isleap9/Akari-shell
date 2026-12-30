import QtQuick
// Material switch: outlined when off, a check on the thumb when on.
Rectangle {
  id: root
  property bool on: false
  signal toggled()
  implicitWidth: 52; implicitHeight: 32; radius: 16
  color: on ? Theme.accent : Theme.ctl
  border.width: on ? 0 : 2; border.color: Theme.line
  activeFocusOnTab: true
  Accessible.role: Accessible.CheckBox
  Accessible.checked: on
  Keys.onSpacePressed: toggled()
  Behavior on color { ColorAnimation { duration: Theme.ms(180) } }
  Rectangle { anchors.fill: parent; anchors.margins: -4; radius: 20; color: "transparent"; border.width: 2; border.color: Theme.accent; visible: root.activeFocus }
  Rectangle {
    anchors.centerIn: thumb; width: 40; height: 40; radius: 20
    color: root.on ? Theme.accent : Theme.fg; opacity: m.pressed ? 0.14 : m.containsMouse ? 0.08 : 0
    Behavior on opacity { NumberAnimation { duration: Theme.ms(140) } }
  }
  Rectangle {
    id: thumb
    property real d: m.pressed ? 28 : root.on ? 24 : 16
    property real mid: root.on ? root.width - 16 : 16
    width: d; height: d; radius: d / 2
    anchors.verticalCenter: parent.verticalCenter
    x: mid - d / 2
    color: root.on ? Theme.ink : Theme.line
    Behavior on mid { Move { base: 300 } }
    Behavior on d { Move { base: 240 } }
    Behavior on color { ColorAnimation { duration: Theme.ms(180) } }
    Icon { anchors.centerIn: parent; name: "check"; size: 16; on: true; color: Theme.accent; opacity: root.on ? 1 : 0; scale: root.on ? 1 : 0.4; Behavior on opacity { NumberAnimation { duration: Theme.ms(160) } } Behavior on scale { Move { base: 260 } } }
  }
  MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.toggled() }
}
