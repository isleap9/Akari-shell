import QtQuick
import QtQuick.Layouts
import qs.core
import qs.settings.pieces
import qs.ui
import "../../core/Schema.js" as Schema
// Settings > Bar: a large picture of the bar, its edge, and its looks. Pointing at a look shows it in the large one. A look keeps your widgets; the ones made for it are one press away.
ColumnLayout {
  id: root
  readonly property string look: Cfg.barLook
  readonly property bool offers: !Cfg.furnished(look)
  readonly property bool past: Object.keys(Cfg.o.saved).length > 0
  signal go(string id)
  readonly property bool own: Schema.PAGES.find((p) => p.id === "bar").groups.find((g) => g.n === "Only for this look").rows.some((r) => Cfg.meets(r.when))
  property string eyed: ""
  readonly property var says: ({ frame: "One bar along the whole edge", tabs: "A tab for each group of widgets", ends: "One part at each end", notch: "One part that grows out of the edge", island: "One part that floats", pills: "A floating part for each group" })
  readonly property string now: eyed || look
  spacing: 2
  SetStage {
    big: true; look: root.now
    readonly property real ratio: Screen.height ? Screen.width / Screen.height : 16 / 9
    Layout.alignment: Qt.AlignHCenter; implicitWidth: Math.min(root.width, 200 * ratio); implicitHeight: Math.round(implicitWidth / ratio)
    radius: Math.min(16, Theme.radius); border.width: 1; border.color: Theme.line
  }
  Say {
    Layout.alignment: Qt.AlignHCenter; Layout.topMargin: 6; Layout.bottomMargin: 8; color: Theme.dim
    text: (Schema.PRESETS[root.now]?.[0] ?? Bars.all[Bars.worn]?.name ?? "Your own") + (root.says[root.now] ? ": " + root.says[root.now].toLowerCase() : "")
  }
  SetPick {
    first: true; last: true; icon: ({ top: "toolbar", bottom: "bottom_navigation", left: "side_navigation", right: "right_panel_open" })[Cfg.o.bar.edge]
    key: "bar.edge"; title: "Position"; hint: "The side of the screen the bar is on"; options: Schema.EDGES; value: Cfg.o.bar.edge; onPicked: (v) => Cfg.set("bar.edge", v)
  }
  GridLayout {
    Layout.topMargin: 8
    Layout.fillWidth: true; Layout.bottomMargin: 10
    columns: 3; columnSpacing: 8; rowSpacing: 8; uniformCellWidths: true
    Repeater { model: Schema.BAR_LOOKS.map((k) => [k, Schema.PRESETS[k][0]]); SetShape { onPeek: (k, on) => { if (on) root.eyed = k; else if (root.eyed === k) root.eyed = "" } } }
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
