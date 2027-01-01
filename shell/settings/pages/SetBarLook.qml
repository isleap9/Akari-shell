import QtQuick
import QtQuick.Layouts
import qs.core
import qs.settings.pieces
import "../../core/Schema.js" as Schema
// Settings > Bar: how the bar looks. A look keeps your widgets; the ones made for it are one press away.
ColumnLayout {
  id: root
  readonly property string look: Cfg.barLook
  readonly property bool offers: !Cfg.furnished(look)
  readonly property bool past: Object.keys(Cfg.o.saved).length > 0
  signal go(string id)
  readonly property bool own: Schema.PAGES.find((p) => p.id === "bar").groups.find((g) => g.n === "Only for this look").rows.some((r) => Cfg.meets(r.when))
  spacing: 2
  GridLayout {
    Layout.fillWidth: true; Layout.bottomMargin: 10
    columns: 3; columnSpacing: 8; rowSpacing: 8; uniformCellWidths: true
    Repeater { model: Schema.BAR_LOOKS.map((k) => [k, Schema.PRESETS[k][0]]); SetShape {} }
  }
  SetLink {
    visible: root.own; first: true; last: !back.visible; icon: "tune"
    title: "Options for " + (Schema.PRESETS[root.look]?.[0] ?? Bars.all[Bars.worn]?.name ?? "this bar"); hint: "What only this look can do"
    onClicked: root.go("barOwn")
  }
  SetRow {
    id: back
    visible: root.offers || root.past; first: !root.own; last: true; icon: root.offers ? "widgets" : "undo"
    title: root.offers ? "Widgets made for this look" : "Back to the bar you had"
    hint: root.offers ? "Takes the place of the ones you have" : "Undoes the last change of look or its widgets"
    SetTap { visible: root.past; tone: "text"; text: "Go back"; label: "Go back to the bar you had"; onClicked: Cfg.preset("before") }
    SetTap { visible: root.offers; tone: "tonal"; text: "Use them"; label: "Use the widgets made for this look"; onClicked: Cfg.furnish(root.look) }
  }
}
