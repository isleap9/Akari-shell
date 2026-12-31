import QtQuick
// The power menu on the side of the frame: icons only, with arrow keys.
Item {
  id: root
  required property var bar
  readonly property var items: [
    ["logout", "Log out", () => root.bar.dispatch("hl.dsp.exit()", "exit")], ["power_settings_new", "Shut down", () => Sys.sh("systemctl poweroff")],
    ["lock", "Lock", () => Sys.lock()], ["bedtime", "Sleep", () => Sys.sh("systemctl suspend")], ["cached", "Restart", () => Sys.sh("systemctl reboot")]]
  implicitWidth: 80 + 26; implicitHeight: items.length * 92 - 12 + 32
  Column {
    id: list
    property int cur: 0
    x: 16; y: 16; spacing: 12; focus: true
    Component.onCompleted: forceActiveFocus()
    function go(i) { root.bar.close(); root.items[i][2]() }
    Keys.onUpPressed: cur = Math.max(0, cur - 1)
    Keys.onDownPressed: cur = Math.min(root.items.length - 1, cur + 1)
    Keys.onReturnPressed: go(cur)
    Repeater {
      model: root.items
      Rectangle {
        id: b
        required property var modelData
        required property int index
        readonly property bool sel: list.cur === index
        width: 80; height: 80; radius: bm.pressed ? 14 : sel ? 30 : 22; color: sel ? Theme.secondC : Theme.card
        Accessible.role: Accessible.Button; Accessible.name: modelData[1]
        Behavior on radius { Move { base: 260 } }
        Behavior on color { ColorAnimation { duration: Theme.ms(180) } }
        Ripple { area: bm; ink: Theme.fg }
        Icon { anchors.centerIn: parent; name: b.modelData[0]; size: 36; color: b.sel ? Theme.secondInk : Theme.fg }
        MouseArea { id: bm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onEntered: list.cur = b.index; onClicked: list.go(b.index) }
      }
    }
  }
}
