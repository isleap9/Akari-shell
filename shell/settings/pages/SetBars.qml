import QtQuick
import QtQuick.Layouts
import qs.core
import qs.settings.pieces
import "../../core/Schema.js" as Schema
// Settings > Bar > Generated bars: only the bars the akari-bar skill made, and a field to ask for one.
ColumnLayout {
  id: root
  spacing: 2
  property string sure: ""
  readonly property var ids: Object.keys(Bars.all).sort((a, b) => Bars.all[a].name.localeCompare(Bars.all[b].name))
  function about(id) {
    const s = Bars.all[id].settings
    const n = ["bar.start", "bar.center", "bar.end"].reduce((t, k) => t + s[k].length, 0)
    return Schema.BAR_STYLES.find((x) => x[0] === s["bar.style"])[1] + ", " + Schema.EDGES.find((x) => x[0] === s["bar.edge"])[1].toLowerCase() + ", " + n + (n === 1 ? " widget" : " widgets") + (Bars.all[id].form ? "" : ", plain shape")
  }
  Component.onCompleted: Bars.scan()
  Repeater {
    model: root.ids
    SetRow {
      id: row
      required property string modelData
      required property int index
      readonly property bool here: Bars.worn === modelData
      first: index === 0; icon: here ? "check_circle" : "auto_awesome"; tint: here ? Theme.accent : Theme.dim
      title: Bars.all[modelData]?.name ?? ""; hint: Bars.all[modelData] ? root.about(modelData) : ""
      SetTap { tone: "text"; ink: Theme.bad; text: root.sure === row.modelData ? "Really delete" : "Delete"; label: text + " " + row.title; onClicked: { if (root.sure === row.modelData) Bars.drop(row.modelData); else root.sure = row.modelData } }
      SetTap { tone: "tonal"; toggle: true; text: "Use"; label: "Use " + row.title; onClicked: Bars.wear(row.modelData) }
    }
  }
  SetRow {
    first: !root.ids.length; last: true; air: 28; icon: "add"
    title: "Make a bar"; hint: root.ids.length ? "With Claude Code or OpenCode" : "Describe it, and Claude Code or OpenCode draws it"
    SetInput { id: want; name: "Make a bar"; hint: "e.g. neon blades"; Layout.preferredWidth: Math.min(250, root.width / 3); onReturned: start.clicked() }
    SetTap { id: start; tone: "tonal"; icon: "arrow_forward"; size: 20; label: "Make a bar"; onClicked: { Sys.askAi("bar", want.text); want.clear() } }
  }
}
