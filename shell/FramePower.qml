import QtQuick
// The power menu on the side of the frame, or in a row under the island: icons only, with arrow keys.
Item {
  id: root
  required property var bar
  readonly property var items: [
    ["lock", "Lock", () => Sys.lock()],
    ["logout", "Log out", () => root.bar.dispatch("hl.dsp.exit()", "exit")], ["power_settings_new", "Shut down", () => Sys.sh("systemctl poweroff")],
    [], ["bedtime", "Sleep", () => Sys.sh("systemctl suspend")], ["cached", "Restart", () => Sys.sh("systemctl reboot")]]
  readonly property bool flat: bar.pod && !bar.vertical
  readonly property int long: items.length * 96 - 16 + 32
  readonly property int side: bar.flipped ? 6 : 16
  implicitWidth: flat ? long : bar.pod ? 112 : side + 80 + (bar.flipped ? 16 : 6); implicitHeight: flat ? 112 : long
  Along {
    id: list
    property int cur: 0
    vertical: !root.flat; x: root.side; y: 16; spacing: 16; focus: true
    Component.onCompleted: forceActiveFocus()
    function go(i) { root.bar.close(); root.items[i][2]() }
    function step(d) { let i = cur + d; if (root.items[i] && !root.items[i].length) i += d; if (root.items[i]) cur = i }
    Keys.onUpPressed: step(-1)
    Keys.onDownPressed: step(1)
    Keys.onLeftPressed: step(-1)
    Keys.onRightPressed: step(1)
    Keys.onReturnPressed: go(cur)
    Repeater {
      model: root.items
      Rectangle {
        id: b
        required property var modelData
        required property int index
        readonly property bool sel: list.cur === index
        width: 80; height: 80; radius: bm.pressed ? 12 : sel ? 28 : 20; color: pic ? "transparent" : sel ? Theme.secondC : Theme.card
        readonly property bool pic: !modelData.length      // the picture between the buttons
        Accessible.role: pic ? Accessible.Graphic : Accessible.Button; Accessible.name: pic ? "" : modelData[1]
        Behavior on radius { NumberAnimation { duration: Theme.ms(200); easing.type: Easing.OutCubic } }
        Behavior on color { ColorAnimation { duration: Theme.ms(200) } }
        Ripple { area: bm; ink: b.sel ? Theme.secondInk : Theme.fg }
        AnimatedImage { visible: b.pic; anchors.fill: parent; source: b.pic ? Qt.resolvedUrl("art/kurukuru.gif") : ""; playing: visible && Cfg.o.motion.speed > 0; speed: 0.7; fillMode: Image.PreserveAspectFit; asynchronous: true }
        Icon { visible: !b.pic; anchors.centerIn: parent; name: b.modelData[0] ?? ""; on: true; size: 41; color: b.sel ? Theme.secondInk : Theme.fg }
        MouseArea { id: bm; anchors.fill: parent; enabled: !b.pic; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onEntered: list.cur = b.index; onClicked: list.go(b.index) }
      }
    }
  }
}
