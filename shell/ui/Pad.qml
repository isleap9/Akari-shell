import QtQuick
import QtQuick.Layouts
import qs.core
// The frame's button: filled, tonal, or bare with `tone: "text"`. Round, squarer while on, tight and wider while pressed.
Rectangle {
  id: root
  property var hue: Theme          // or Cover, for the colours of the album cover
  property string icon
  property string text
  property string tone: "filled"
  property bool toggle: false      // looks switched off until it is `on`
  property bool on: false
  property bool round: true
  property int size: 24            // of the icon
  property real pt: 12
  property real pad: 8
  property color fill: tone === "text" ? "transparent" : on && tone === "tonal" ? root.hue.second : on || (tone === "filled" && !toggle) ? root.hue.accent : toggle && tone === "filled" ? Theme.ctl : root.hue.secondC
  property color ink: tone === "text" ? Theme.dim : on && tone === "tonal" ? Theme.bg : on || (tone === "filled" && !toggle) ? root.hue.ink : toggle && tone === "filled" ? Theme.dim : root.hue.secondInk
  readonly property alias hovered: m.containsMouse
  readonly property real inside: row.implicitWidth
  signal clicked()
  signal rightClicked()
  implicitHeight: Math.round((icon ? size : 20) + pad * 2)
  implicitWidth: text ? row.implicitWidth + 24 : implicitHeight
  Layout.preferredWidth: implicitWidth + (m.pressed && root.round ? 14 : 0)
  Behavior on Layout.preferredWidth { Move { base: 260 } }
  radius: m.pressed ? 8 : on ? 12 : round ? height / 2 : 16
  color: enabled ? fill : tone === "text" ? "transparent" : Theme.tint(Theme.fg, 0.1)
  Behavior on radius { NumberAnimation { duration: Theme.ms(200); easing.type: Easing.OutCubic } }
  Behavior on color { ColorAnimation { duration: Theme.ms(200) } }
  Accessible.role: Accessible.Button; Accessible.name: text || icon
  readonly property color mark: enabled ? ink : Theme.tint(Theme.fg, 0.38)
  Ripple { area: m; ink: root.ink }
  Row {
    id: row
    anchors.centerIn: parent; spacing: 8
    Icon { visible: root.icon; name: root.icon; size: root.size; on: !root.toggle || root.on; color: root.mark; anchors.verticalCenter: parent.verticalCenter }
    Say { visible: root.text; text: root.text; pt: root.pt; color: root.mark; anchors.verticalCenter: parent.verticalCenter }
  }
  MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton; cursorShape: Qt.PointingHandCursor; onClicked: (e) => e.button === Qt.RightButton ? root.rightClicked() : root.clicked() }
}
