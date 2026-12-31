import QtQuick
import QtQuick.Layouts
import "Schema.js" as Schema
// Settings > Bar: how the bar looks and which edge it is on. A look keeps your widgets; the ones made for it are one press away.
ColumnLayout {
  id: root
  property bool last: true
  readonly property string look: Cfg.barLook
  readonly property bool offers: !Cfg.furnished(look)
  readonly property bool past: Object.keys(Cfg.o.saved).length > 0
  spacing: 2
  GridLayout {
    Layout.fillWidth: true; Layout.bottomMargin: 10
    columns: 3; columnSpacing: 8; rowSpacing: 8; uniformCellWidths: true
    Repeater { model: Object.keys(Schema.PRESETS).map((k) => [k, Schema.PRESETS[k][0]]); SetShape {} }
  }
  SetRow {
    visible: root.offers; first: true; icon: "widgets"; title: "Widgets made for this look"; hint: "Takes the place of the ones you have"
    SetTap { tone: "tonal"; text: "Use them"; label: "Use the widgets made for this look"; onClicked: Cfg.furnish(root.look) }
  }
  SetRow {
    visible: root.past; first: !root.offers; icon: "undo"; title: "Back to the bar you had"; hint: "Undoes the last change of look or its widgets"
    SetTap { tone: "tonal"; text: "Go back"; label: "Go back to the bar you had"; onClicked: Cfg.preset("before") }
  }
  SetPick {
    first: !root.offers && !root.past; last: root.last
    icon: ({ top: "toolbar", bottom: "bottom_navigation", left: "side_navigation", right: "right_panel_open" })[Cfg.o.bar.edge]
    key: "bar.edge"; title: "Edge"; hint: "The side of the screen it is on"; options: Schema.EDGES; value: Cfg.o.bar.edge; onPicked: (v) => Cfg.set("bar.edge", v)
  }
}
