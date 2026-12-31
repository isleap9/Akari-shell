import QtQuick
import qs.core
// Button: icon, text or both. Tonal by default; `on` is filled, `flat` has no fill, `danger` is for destructive ones.
// The corners tighten while pressed.
Rectangle {
  id: root
  property var hue: Theme          // or Cover, for the colours of the album cover
  property string icon
  property string text
  property string tail             // icon after the text
  property bool on: false
  property bool flat: false
  property bool danger: false
  property bool square: false      // rounded square, for toggles that are on
  property int h: 40
  property int iconSize: Math.round(h * 0.52)
  property alias hovered: m.containsMouse
  property color ink: danger ? (flat ? Theme.bad : Theme.badInk) : on ? root.hue.ink : flat ? Theme.dim : root.hue.secondInk
  signal clicked()
  signal rightClicked()
  implicitHeight: h
  implicitWidth: text ? row.implicitWidth + h * (icon || tail ? 0.8 : 1) : h
  radius: m.pressed ? h * 0.22 : square ? h * 0.32 : h / 2
  color: flat ? "transparent" : danger ? Theme.badC : on ? root.hue.accent : root.hue.secondC
  opacity: enabled ? 1 : 0.38
  activeFocusOnTab: true
  Accessible.role: Accessible.Button
  Accessible.name: text || icon
  Keys.onReturnPressed: clicked()
  Keys.onSpacePressed: clicked()
  Behavior on radius { Move { base: 260 } }
  Behavior on color { ColorAnimation { duration: Theme.ms(160) } }
  Ripple { area: m; ink: root.ink }
  Rectangle { anchors.fill: parent; anchors.margins: -3; radius: parent.radius + 3; color: "transparent"; border.width: 2; border.color: root.hue.accent; visible: root.activeFocus }
  Row {
    id: row
    anchors.centerIn: parent
    spacing: 8
    Icon { visible: root.icon; name: root.icon; size: root.iconSize; color: root.ink; on: root.on || m.containsMouse; anchors.verticalCenter: parent.verticalCenter }
    Txt { visible: root.text; text: root.text; color: root.ink; step: -1; weight: Font.DemiBold; anchors.verticalCenter: parent.verticalCenter }
    Icon { visible: root.tail; name: root.tail; size: 20; color: root.ink; anchors.verticalCenter: parent.verticalCenter }
  }
  MouseArea {
    id: m
    anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    onClicked: (e) => e.button === Qt.RightButton ? root.rightClicked() : root.clicked()
  }
}
