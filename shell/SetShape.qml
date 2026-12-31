import QtQuick
import QtQuick.Layouts
// A miniature of one bar shape, on the edge the bar is on.
Rectangle {
  id: sh
  required property var modelData
  readonly property string kind: modelData[0]
  readonly property bool here: Cfg.o.bar.style === kind
  readonly property string e: Cfg.o.bar.edge
  readonly property bool v: e === "left" || e === "right"
  readonly property color ink: here ? Theme.accent : Theme.line
  function pick() { Cfg.set("bar.style", kind) }
  Layout.fillWidth: true; implicitHeight: 140; radius: sm.pressed ? 12 : here ? Theme.radius : Math.min(20, Theme.radius)
  color: here ? Theme.secondC : Theme.card
  Behavior on radius { Ease {} }
  Behavior on color { ColorAnimation { duration: Theme.ms(300) } }
  activeFocusOnTab: true
  Accessible.role: Accessible.RadioButton; Accessible.name: modelData[1] + " bar"; Accessible.checked: here; Accessible.onPressAction: pick()
  Keys.onReturnPressed: pick()
  Keys.onSpacePressed: pick()
  SetWave { area: sm }
  SetFocus {}
  Rectangle {
    id: mini
    x: 16; y: 16; width: parent.width - 32; height: 78; radius: 8; color: Theme.bg; clip: true
    Repeater {
      model: sh.kind === "hug" || sh.kind === "frame" ? 2 : 0
      Corner { required property int index; size: 12; color: sh.ink; turn: ({ top: [0, 1], bottom: [3, 2], left: [0, 3], right: [1, 2] })[sh.e][index]
        x: sh.v ? (sh.e === "left" ? 11 : mini.width - 23) : index ? mini.width - 12 : 0; y: sh.v ? (index ? mini.height - 12 : 0) : sh.e === "top" ? 11 : mini.height - 23 }
    }
    Rectangle { visible: sh.kind === "frame"; anchors.fill: parent; radius: 8; color: "transparent"; border.width: 5; border.color: sh.ink }
    Repeater {
      model: ({ live: [[0.04, 0.2], [0.36, 0.28], [0.76, 0.2]], frame: [[0, 1]], hug: [[0, 1]], full: [[0, 1]], floating: [[0.04, 0.92]], split: [[0.04, 0.22], [0.4, 0.2], [0.74, 0.22]], island: [[0.27, 0.46]] })[sh.kind]
      Rectangle {
        required property var modelData
        readonly property int t: 11
        readonly property int g: ["full", "hug", "frame"].includes(sh.kind) ? 0 : 4
        color: sh.ink; radius: g ? t / 2 : 0
        width: sh.v ? t : mini.width * modelData[1]; height: sh.v ? mini.height * modelData[1] : t
        x: sh.v ? (sh.e === "left" ? g : mini.width - t - g) : mini.width * modelData[0]
        y: sh.v ? mini.height * modelData[0] : sh.e === "top" ? g : mini.height - t - g
      }
    }
  }
  Say { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 14 } text: sh.modelData[1]; weight: Font.Medium; color: sh.here ? Theme.secondInk : Theme.fg }
  MouseArea { id: sm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: sh.pick() }
}
