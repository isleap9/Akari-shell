import QtQuick
// Button: icon, text or both. Its corners tighten while pressed.
Rectangle {
  id: root
  property string icon
  property string text
  property string tail             // icon after the text
  property bool on: false          // filled with the accent
  property bool flat: false        // no fill until you point at it
  property bool danger: false
  property int h: 40
  property int iconSize: Math.round(h * 0.52)
  property alias hovered: m.containsMouse
  property color ink: danger ? Theme.bad : on ? Theme.ink : Theme.fg
  signal clicked()
  signal rightClicked()
  implicitHeight: h
  implicitWidth: text ? row.implicitWidth + h * 0.8 : h
  radius: Math.min(h / 2, m.pressed ? h * 0.28 : h / 2)
  color: on ? Theme.accent : flat ? "transparent" : Theme.ctl
  opacity: enabled ? 1 : 0.4
  activeFocusOnTab: true
  Accessible.role: Accessible.Button
  Accessible.name: text || icon
  Keys.onReturnPressed: clicked()
  Keys.onSpacePressed: clicked()
  Behavior on radius { NumberAnimation { duration: Theme.ms(160); easing.type: Easing.OutCubic } }
  Behavior on color { ColorAnimation { duration: Theme.ms(160) } }
  Rectangle {
    anchors.fill: parent; radius: parent.radius; color: root.ink
    opacity: m.pressed ? 0.14 : m.containsMouse ? 0.08 : 0
    Behavior on opacity { NumberAnimation { duration: Theme.ms(120) } }
  }
  Rectangle { anchors.fill: parent; radius: parent.radius; color: "transparent"; border.width: 2; border.color: Theme.accent; visible: root.activeFocus }
  Row {
    id: row
    anchors.centerIn: parent
    spacing: 8
    Icon { visible: root.icon; name: root.icon; size: root.iconSize; color: root.ink; on: root.on || m.containsMouse; anchors.verticalCenter: parent.verticalCenter }
    Txt { visible: root.text; text: root.text; color: root.ink; step: -1; font.weight: Font.Bold; anchors.verticalCenter: parent.verticalCenter }
    Icon { visible: root.tail; name: root.tail; size: 20; color: root.ink; anchors.verticalCenter: parent.verticalCenter }
  }
  MouseArea {
    id: m
    anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    onClicked: (e) => e.button === Qt.RightButton ? root.rightClicked() : root.clicked()
  }
}
