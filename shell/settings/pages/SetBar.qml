import QtQuick
import QtQuick.Layouts
import qs.core
import qs.ui
import "../../core/Schema.js" as Schema
import "../../core/Places.js" as Places
// Settings > Bar > Widgets: which widget goes where. A click on one opens its settings.
ColumnLayout {
  id: root
  spacing: 2
  readonly property var lanes: [["start", "Start"], ["center", "Middle"], ["end", "End"]]
  signal go(string id)
  Say { Layout.fillWidth: true; Layout.leftMargin: 8; Layout.bottomMargin: 6; pt: 11; color: Theme.line; wrapMode: Text.Wrap; text: "Drag to move or add, drop outside to remove. Click one with a gear for its settings" }
  Item {
    id: table
    z: 5
    Layout.fillWidth: true; implicitHeight: row.implicitHeight
    property string over: ""
    property int slot: 0
    function page(name) { return Places.WIDGETS[name] ?? "" }
    function settings(name) { if (page(name)) root.go(page(name)) }
    function put(name, lane, at) {
      const next = {}
      for (const l of ["start", "center", "end"]) next[l] = Cfg.o.bar[l].filter((n) => n !== name)
      if (lane) next[lane].splice(at, 0, name)
      for (const l in next) if (JSON.stringify(next[l]) !== JSON.stringify(Cfg.o.bar[l])) Cfg.set("bar." + l, next[l])
      // The keyboard stays on the widget that moved.
      if (lane) Qt.callLater(() => { for (let i = 0; i < rep.count; i++) if (rep.itemAt(i).key === lane) rep.itemAt(i).grab(name) })
    }
    function aim(px, py) {
      over = ""
      for (let i = 0; i < rep.count; i++) {
        const it = rep.itemAt(i), p = it.mapFromItem(table, px, py)
        if (it.contains(p)) { over = it.key; slot = Math.max(0, Math.round((p.y - 40) / 44)) }
      }
    }
    RowLayout {
      id: row
      anchors { left: parent.left; right: parent.right }
      spacing: 2; uniformCellSizes: true
      Repeater {
        id: rep
        model: root.lanes
        Rectangle {
          id: col
          required property var modelData
          required property int index
          readonly property string key: modelData[0]
          function grab(name) { for (let i = 0; i < chips.count; i++) if (chips.itemAt(i).name === name) chips.itemAt(i).forceActiveFocus() }
          Layout.fillWidth: true; Layout.fillHeight: true
          implicitHeight: 62 + Math.max(...["start", "center", "end"].map((l) => Cfg.o.bar[l].length)) * 44 + 20
          color: table.over === key ? Theme.primaryC : Theme.card
          topLeftRadius: index === 0 ? Theme.radius : 4; bottomLeftRadius: topLeftRadius; topRightRadius: index === 2 ? Theme.radius : 4; bottomRightRadius: topRightRadius
          Behavior on color { ColorAnimation { duration: Theme.ms(200) } }
          Say { x: 20; y: 12; text: col.modelData[1]; pt: 11; weight: Font.Medium; color: Theme.dim }
          Column {
            x: 8; y: 40; width: parent.width - 16; spacing: 4
            Repeater { id: chips; model: Cfg.o.bar[col.key]; SetChip { required property string modelData; required property int index; board: table; lane: col.key; place: index; name: modelData; width: parent.width } }
          }
        }
      }
    }
  }
  Flow {
    Layout.fillWidth: true; Layout.topMargin: 8; spacing: 8
    readonly property var free: Schema.MODULES.filter((m) => !["start", "center", "end"].some((l) => Cfg.o.bar[l].includes(m[0])))
    Repeater { model: parent.free; SetAdd { required property var modelData; board: table; name: modelData[0] } }
  }
}
