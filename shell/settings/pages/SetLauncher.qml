import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.core
import qs.settings.pieces
// Settings > App launcher: apps the launcher leaves out of its apps and results.
ColumnLayout {
  id: root
  spacing: 2
  readonly property var hidden: Cfg.o.launcher.hidden
  SetList {
    visible: root.hidden.length > 0
    values: root.hidden.map((id) => { const e = DesktopEntries.applications.values.length ? DesktopEntries.byId(id) : null; return { label: e?.name ?? id, hint: e ? "" : "Not installed", app: e?.icon ?? "application-x-executable" } })
    onMoved: (from, to) => { const p = root.hidden.slice(); p.splice(to, 0, p.splice(from, 1)[0]); Cfg.set("launcher.hidden", p) }
    onRemoved: (i) => Cfg.set("launcher.hidden", root.hidden.filter((x, k) => k !== i))
  }
  SetPop {
    id: hide
    first: !root.hidden.length; last: true; icon: "visibility_off"; title: "Hide an app"; hint: "Hidden apps don't show in the grid or in results"; tall: 400
    body: SetApps { options: DesktopEntries.applications.values.filter((a) => !a.noDisplay && !root.hidden.includes(a.id)).map((a) => [a.id, a.name]).sort((a, b) => a[1].localeCompare(b[1])); onPicked: (v) => { Cfg.set("launcher.hidden", root.hidden.concat([v])); hide.close() } }
  }
}
