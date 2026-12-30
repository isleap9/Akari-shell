import QtQuick
Rectangle {
  id: root
  property bool on: false
  signal toggled()
  implicitWidth: 52; implicitHeight: 32; radius: 16
  color: on ? Theme.accent : Theme.ctl
  border.width: activeFocus ? 2 : 0; border.color: Theme.fg
  activeFocusOnTab: true
  Accessible.role: Accessible.CheckBox
  Accessible.checked: on
  Keys.onSpacePressed: toggled()
  Behavior on color { ColorAnimation { duration: Theme.ms(180) } }
  Rectangle {
    property int d: m.pressed ? 26 : root.on ? 24 : 16
    width: d; height: d; radius: d / 2
    anchors.verticalCenter: parent.verticalCenter
    x: root.on ? root.width - d - 4 : (root.height - d) / 2
    color: root.on ? Theme.ink : Theme.dim
    Behavior on x { Move { base: 260 } }
    Behavior on d { NumberAnimation { duration: Theme.ms(140) } }
  }
  MouseArea { id: m; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.toggled() }
}
