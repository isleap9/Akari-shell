import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.core
import qs.settings.pieces
// Settings > Dock: the pinned apps.
ColumnLayout {
  id: root
  spacing: 2
  readonly property var pins: Cfg.o.dock.pinned
  SetList {
    visible: root.pins.length > 0
    values: root.pins.map((id) => { const e = DesktopEntries.applications.values.length ? DesktopEntries.byId(id) : null; return { label: e?.name ?? id, hint: e ? "" : "Not installed", app: e?.icon ?? "application-x-executable" } })
    onMoved: (from, to) => { const p = root.pins.slice(); p.splice(to, 0, p.splice(from, 1)[0]); Cfg.set("dock.pinned", p) }
    onRemoved: (i) => Cfg.set("dock.pinned", root.pins.filter((x, k) => k !== i))
  }
  SetPop {
    id: pin
    first: !root.pins.length; last: true; icon: "add"; title: "Pin an app"; hint: "Drag the ones above to change their order"; tall: 400
    body: SetApps { options: DesktopEntries.applications.values.filter((a) => !a.noDisplay && !root.pins.includes(a.id)).map((a) => [a.id, a.name]).sort((a, b) => a[1].localeCompare(b[1])); onPicked: (v) => { Cfg.set("dock.pinned", root.pins.concat([v])); pin.close() } }
  }
}
