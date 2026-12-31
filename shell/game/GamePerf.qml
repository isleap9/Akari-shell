import QtQuick
import QtQuick.Layouts
import qs.core
import qs.services
import qs.ui

// Performance card of the game bar. Uses Perf while it is on screen; when pinned it shows a once-a-second snapshot.
Item {
  id: root
  property bool frozen: false
  property var snap: ({})
  readonly property var n: frozen ? (snap?.perf ?? ({})) : Perf.v
  function pct(v) { return v === undefined || v === null || isNaN(v) ? "—" : Math.round(v) + "%" }
  function temp(v) { return v ? Math.round(v) + "°" : "" }
  function tempo(v, t) { const s = temp(t); return s ? v + "  " + s : v }
  readonly property var stats: [
    { label: tempo("CPU", n.ctemp), value: pct(n.cpu) },
    { label: tempo("GPU", n.gtemp), value: n.gname ? pct(n.gpu) : "—" },
    { label: "Memory", value: n.memt ? Math.round(100 * (n.mem ?? 0) / n.memt) + "%" : "—" },
    { label: "VRAM", value: n.vramt ? Math.round(100 * (n.vram ?? 0) / n.vramt) + "%" : "—" },
    { label: "Down", value: Perf.rate(n.down ?? 0) },
    { label: "Up", value: Perf.rate(n.up ?? 0) }
  ]
  Component.onCompleted: Perf.users++
  Component.onDestruction: Perf.users--
  GridLayout {
    anchors.fill: parent
    columns: 2
    columnSpacing: 8; rowSpacing: 8
    Repeater {
      model: root.stats
      Rectangle {
        required property var modelData
        Layout.fillWidth: true
        Layout.fillHeight: true
        radius: 12
        color: Theme.ctl
        ColumnLayout {
          anchors { fill: parent; leftMargin: 10; rightMargin: 10; topMargin: 6; bottomMargin: 6 }
          spacing: 0
          Txt { Layout.fillWidth: true; text: modelData.label; step: -3; color: Theme.dim }
          Txt { Layout.fillWidth: true; text: modelData.value; step: 0; weight: Font.Bold }
        }
      }
    }
  }
}
