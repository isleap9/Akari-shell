import QtQuick
import qs.core
import qs.settings.pieces
// A split button: the left half acts, the right half opens a menu. `items` are [icon, label, what it does, chosen].
Item {
  id: root
  property var hue: Theme          // or Cover, for the colours of the album cover
  property string icon
  property string text
  property bool tonal: true
  property bool up: true           // which way the menu opens
  property real least: 0           // smallest width of the left half
  property real most: 220
  property var items: []
  property bool open: false
  property bool own: true          // draws its menu itself; off when something else shows one while `open`
  property string family: Theme.font
  signal clicked()
  readonly property color fill: !enabled ? Theme.tint(Theme.fg, 0.1) : tonal ? root.hue.secondC : root.hue.accent
  readonly property color ink: !enabled ? Theme.tint(Theme.fg, 0.38) : tonal ? root.hue.secondInk : root.hue.ink
  implicitHeight: 36; implicitWidth: left.width + 38
  z: open ? 10 : 0
  Accessible.role: Accessible.Button
  Accessible.name: root.text || root.icon || "Button"
  Accessible.description: root.items.length ? "Opens a menu of choices" : ""
  Accessible.onPressAction: root.clicked()
  Rectangle {
    id: left
    width: Math.max(root.least, Math.min(root.most, row.implicitWidth + 24)); height: 36; color: root.fill
    topLeftRadius: 18; bottomLeftRadius: 18; topRightRadius: 6; bottomRightRadius: 6
    Row {
      id: row
      anchors.centerIn: parent; spacing: 8
      Icon { visible: root.icon; name: root.icon; on: true; size: 20; color: root.ink; anchors.verticalCenter: parent.verticalCenter }
      Say { text: root.text; family: root.family; width: Math.min(implicitWidth, root.most - (root.icon ? 52 : 24)); color: root.ink; anchors.verticalCenter: parent.verticalCenter }
    }
    SetWave { area: lm; ink: root.ink }
    MouseArea { id: lm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.clicked() }
  }
  Rectangle {
    anchors.right: parent.right; width: 36; height: 36; color: root.fill
    topRightRadius: 18; bottomRightRadius: 18; topLeftRadius: root.open ? 18 : 6; bottomLeftRadius: topLeftRadius
    Behavior on topLeftRadius { Move { base: 300 } }
    Icon { anchors.centerIn: parent; name: "expand_more"; size: 20; color: root.ink; rotation: root.open ? 180 : 0; Behavior on rotation { Move { base: 440 } } }
    SetWave { area: rm; ink: root.ink }
    MouseArea {
      id: rm
      anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
      Accessible.role: Accessible.Button
      Accessible.name: (root.text || root.icon || "Button") + " menu"
      Accessible.onPressAction: root.open = !root.open
      onClicked: root.open = !root.open
    }
  }
  Rectangle {
    anchors.right: parent.right; y: root.up ? -height - 8 : 44
    width: Math.max(180, list.implicitWidth + 8); height: list.implicitHeight + 8; radius: 16
    color: Theme.mix(Theme.bg, Theme.ctl, 0.6); visible: opacity > 0; opacity: root.open && root.own ? 1 : 0; scale: root.open ? 1 : 0.85; transformOrigin: root.up ? Item.BottomRight : Item.TopRight
    Behavior on opacity { NumberAnimation { duration: Theme.ms(160) } }
    Behavior on scale { Move { base: 300 } }
    Column {
      id: list
      x: 4; y: 4
      Repeater {
        model: root.items
        Rectangle {
          id: it
          required property var modelData
          width: Math.max(172, Math.min(300, label.implicitWidth + 60)); height: 40; radius: 12; color: modelData[3] ? root.hue.thirdC : "transparent"
          readonly property color ink: modelData[3] ? root.hue.thirdInk : Theme.fg
          Ripple { area: im; ink: it.ink }
          Icon { x: 12; anchors.verticalCenter: parent.verticalCenter; name: it.modelData[0]; size: 20; color: it.ink }
          Say { id: label; x: 40; width: parent.width - 52; anchors.verticalCenter: parent.verticalCenter; text: it.modelData[1]; color: it.ink }
          MouseArea { id: im; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { root.open = false; it.modelData[2]() } }
        }
      }
    }
  }
}
