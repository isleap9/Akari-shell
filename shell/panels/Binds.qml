import QtQuick
import QtQuick.Layouts
import qs.core
import qs.ui
import "../core/Schema.js" as Schema
// Every keybind at a glance. Click one to run it.
Item {
  id: root
  required property var bar
  readonly property var fixed: [["SUPER + 1 to 0", "Go to a workspace"], ["SUPER + SHIFT + 1 to 0", "Move the window there"], ["SUPER + drag", "Move a window"], ["SUPER + right drag", "Resize a window"]]
  readonly property var all: Cfg.o.keys.filter((k) => k.k).map((k) => [k.k, k.a === "custom" ? k.c : Schema.ACTIONS.find((a) => a.a === k.a)?.n ?? k.a, k]).concat(fixed)
  implicitWidth: 960; implicitHeight: 88 + Math.ceil(all.length / 3) * 38
  RowLayout {
    id: head
    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 20 }
    Txt { Layout.fillWidth: true; text: "Keybinds"; step: 7; weight: Font.Bold }
    Btn { icon: "edit"; text: "Change"; onClicked: { root.bar.close(); Sys.sh("qs -c akari ipc call shell page keybinds") } }
  }
  Grid {
    anchors { left: parent.left; right: parent.right; top: head.bottom; margins: 20; topMargin: 8 }
    columns: 3; flow: Grid.TopToBottom; rows: Math.ceil(root.all.length / 3)
    Repeater {
      model: root.all
      Item {
        id: it
        required property var modelData
        width: (root.width - 40) / 3; height: 38
        Row {
          anchors.verticalCenter: parent.verticalCenter; spacing: 4
          Repeater {
            model: it.modelData[0].split(" + ")
            Rectangle {
              required property string modelData
              width: Math.max(26, cap.implicitWidth + 14); height: 26; radius: 8; color: Theme.secondC
              Txt { id: cap; anchors.centerIn: parent; step: -4; weight: Font.Bold; color: Theme.secondInk; text: ({ SUPER: "Super", SHIFT: "Shift", ALT: "Alt", CTRL: "Ctrl", SPACE: "Space", TAB: "Tab", COMMA: ",", PERIOD: "." })[parent.modelData] ?? parent.modelData }
            }
          }
          Txt { leftPadding: 6; height: 26; text: it.modelData[1]; step: -2; width: Math.min(implicitWidth, 170) }
        }
      }
    }
  }
}
