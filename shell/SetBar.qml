import QtQuick
import QtQuick.Layouts
import "Schema.js" as Schema
// Settings > Bar: ready-made layouts, the shapes, the edge, and which widget goes where.
ColumnLayout {
  id: root
  spacing: 2
  readonly property var lanes: [["start", "Start"], ["center", "Middle"], ["end", "End"]]
  SetPick {
    first: true; icon: "auto_awesome_mosaic"; title: "Ready-made layout"; hint: "Changes the shape and widgets in one go"; empty: "Your own"
    options: Object.keys(Schema.PRESETS).map((k) => [k, Schema.PRESETS[k][0]]).concat(Object.keys(Cfg.o.saved).length ? [["before", "Before"]] : [])
    value: Cfg.o.look.preset
    onPicked: (v) => { if (v !== Cfg.o.look.preset || v === "before") Cfg.preset(v) }
  }
  SetPick { last: true; icon: ({ top: "toolbar", bottom: "bottom_navigation", left: "side_navigation", right: "right_panel_open" })[Cfg.o.bar.edge]; key: "bar.edge"; title: "Edge"; hint: "The side of the screen it is on"; options: Schema.EDGES; value: Cfg.o.bar.edge; onPicked: (v) => Cfg.set("bar.edge", v) }
  SetBars { Layout.fillWidth: true }
  SetHead { text: "Shape" }
  GridLayout {
    Layout.fillWidth: true
    columns: 2; columnSpacing: 8; rowSpacing: 8; uniformCellWidths: true
    Repeater { model: Schema.BAR_STYLES; SetShape {} }
  }
  SetHead { text: "Widgets" }
  Say { Layout.fillWidth: true; Layout.leftMargin: 8; Layout.bottomMargin: 6; pt: 11; color: Theme.line; wrapMode: Text.Wrap; text: "Drag to move, drop outside to remove. Or use the arrow keys and Delete" }
  Item {
    id: table
    z: 5
    Layout.fillWidth: true; implicitHeight: row.implicitHeight
    property string over: ""
    property int slot: 0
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
    Repeater { model: parent.free; SetTap { required property var modelData; tone: "tonal"; toggle: true; icon: "add"; size: 20; pad: 9; text: modelData[1]; label: "Add " + modelData[1] + " to the bar"; onClicked: table.put(modelData[0], "end", 99) } }
  }
}
