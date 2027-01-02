import QtQuick
import QtQuick.Layouts
import qs.core
import qs.settings.pieces
import qs.ui
import "../../core/Schema.js" as Schema
// Settings > Shortcuts: every shortcut, with what it does.
ColumnLayout {
  id: root
  spacing: 2
  function edit(i, k, v) { Cfg.set("keys", Cfg.o.keys.map((x, j) => j === i ? Object.assign({}, x, { [k]: v }) : x)) }
  readonly property var acts: Schema.ACTIONS.map((a) => [a.a, a.n])
  SetLink { first: true; icon: "add"; title: "Add a shortcut"; hint: "It appears at the end"; onClicked: { Cfg.set("keys", Cfg.o.keys.concat([{ k: "", a: "custom", c: "" }])); Qt.callLater(() => rows.itemAt(rows.count - 1)?.start()) } }
  Repeater {
    id: rows
    model: Cfg.o.keys.length
    SetBox {
      id: key
      required property int index
      readonly property var d: Cfg.o.keys[index] ?? ({ k: "", a: "custom" })
      readonly property bool clash: !!d.k && Cfg.o.keys.some((x, j) => j !== index && x.k.replace(/\s/g, "") === d.k.replace(/\s/g, ""))
      readonly property bool own: d.a === "custom"
      readonly property bool tight: width < 640
      function start() { combo.input.forceActiveFocus() }
      last: index === rows.count - 1; label: d.k
      implicitHeight: grid.implicitHeight + 24
      GridLayout {
        id: grid
        anchors { left: parent.left; right: parent.right; leftMargin: 20; rightMargin: 12; verticalCenter: parent.verticalCenter }
        columns: key.tight ? 2 : 4; columnSpacing: 12; rowSpacing: 8
        ColumnLayout {
          spacing: 2; Layout.fillWidth: key.tight
          SetInput { id: combo; Layout.fillWidth: key.tight; Layout.preferredWidth: 210; name: "Keys"; value: key.d.k; hint: "SUPER + T"; onAccepted: (t) => { t = t.toUpperCase().split("+").map((x) => x.trim()).filter((x) => x).join(" + "); if (t !== key.d.k) root.edit(key.index, "k", t); else input.text = t } }
          Say { visible: key.clash; text: "Used twice"; pt: 11; color: Theme.bad; Layout.leftMargin: 8 }
        }
        SetChoice { Layout.alignment: key.tight ? Qt.AlignLeft : Qt.AlignRight; Layout.column: key.tight ? 0 : 2; Layout.row: key.tight ? 1 : 0; name: "Action"; options: root.acts; value: key.d.a; onPicked: (v) => root.edit(key.index, "a", v) }
        Item { visible: key.own || !key.tight; Layout.fillWidth: true; Layout.column: key.tight ? 0 : 1; Layout.columnSpan: key.tight ? 2 : 1; Layout.row: key.tight ? 2 : 0; implicitHeight: 36; SetInput { visible: key.own; anchors.fill: parent; name: "Command"; value: key.d.c ?? ""; hint: "Command"; onAccepted: (t) => root.edit(key.index, "c", t) } }
        SetTap { Layout.column: key.tight ? 1 : 3; Layout.row: 0; Layout.alignment: Qt.AlignRight; icon: "delete"; label: "Remove " + key.d.k; tone: "text"; ink: Theme.bad; pad: 4; toggle: true; onClicked: Cfg.set("keys", Cfg.o.keys.filter((x, j) => j !== key.index)) }
      }
    }
  }
  Say { Layout.fillWidth: true; Layout.margins: 8; pt: 11; color: Theme.line; wrapMode: Text.Wrap; text: "Always on: Super with 1 to 0 switches workspace, and adding Shift moves the window there." }
}
