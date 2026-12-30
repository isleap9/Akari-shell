import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import "Schema.js" as Schema

// Apps, sums and commands. "=" isn't needed for sums; start with ">" to run a command.
Item {
  id: root
  required property var bar
  implicitWidth: 440; implicitHeight: 540
  readonly property var all: DesktopEntries.applications.values.filter((a) => !a.noDisplay).sort((a, b) => a.name.localeCompare(b.name))
  property string q: ""
  function rank(name, t) {
    const n = name.toLowerCase(), i = n.indexOf(t)
    if (i === 0) return 0
    if (i > 0) return n[i - 1] === " " ? 1 : 2
    let k = 0
    for (const ch of n) if (ch === t[k]) k++
    return k === t.length ? 4 : 9
  }
  function sum(t) {
    if (!/^[\d\s.,+\-*\/()%^]+$/.test(t) || !/\d\s*[+\-*\/%^]/.test(t)) return null
    try { const v = Function("return (" + t.replace(/,/g, ".").replace(/\^/g, "**") + ")")(); return isFinite(v) ? Number(v.toFixed(8)) : null } catch (e) { return null }
  }
  readonly property var results: {
    const t = q.trim().toLowerCase()
    if (t.startsWith(">")) return [{ name: "Run " + q.slice(1).trim(), icon: "terminal", run: () => Sys.sh(q.slice(1)) }]
    const out = [], n = t && sum(t)
    if (n !== null && n !== "") out.push({ name: String(n), sub: "Copy the result", icon: "calculate", run: () => Quickshell.clipboardText = String(n) })
    const apps = t ? all.map((a) => ({ a: a, r: Math.min(rank(a.name, t), 3 + rank(a.genericName + " " + a.keywords.join(" "), t)) })).filter((x) => x.r < 6).sort((x, y) => x.r - y.r).map((x) => x.a) : all
    for (const a of apps) out.push({ name: a.name, sub: a.genericName || a.comment, app: a.icon, run: () => a.execute() })
    if (t) for (const p of Schema.PAGES) if (p.n.toLowerCase().includes(t)) out.push({ name: p.n, sub: "Settings", icon: p.icon, run: () => Sys.sh("qs -c akari ipc call shell page " + p.id) })
    if (t && !out.length) out.push({ name: "Search the web for " + q, icon: "travel_explore", run: () => Qt.openUrlExternally("https://duckduckgo.com/?q=" + encodeURIComponent(q)) })
    return out
  }
  function run(r) { if (r) { bar.close(); r.run() } }
  ColumnLayout {
    anchors { fill: parent; margins: 16 }
    spacing: 12
    Field {
      Layout.fillWidth: true; implicitHeight: 52
      icon: "search"; hint: "Apps, sums, or > a command"
      color: Theme.card; input.font.pixelSize: Theme.size + 1
      Component.onCompleted: input.forceActiveFocus()
      onEdited: (t) => { root.q = t; list.currentIndex = 0 }
      input.Keys.onDownPressed: list.incrementCurrentIndex()
      input.Keys.onUpPressed: list.decrementCurrentIndex()
      input.Keys.onReturnPressed: root.run(root.results[list.currentIndex])
      input.Keys.onEscapePressed: root.bar.close()
    }
    ListView {
      id: list
      Layout.fillWidth: true; Layout.fillHeight: true
      clip: true; model: root.results; spacing: 2
      highlightMoveDuration: Theme.ms(180); highlightResizeDuration: 0
      highlight: Rectangle { radius: Theme.inner; color: Theme.tint(Theme.accent, 0.18) }
      delegate: Item {
        id: row
        required property var modelData
        required property int index
        width: list.width; height: 56
        RowLayout {
          anchors { fill: parent; leftMargin: 12; rightMargin: 16 }
          spacing: 14
          AppIcon { visible: !row.modelData.icon; size: 34; icon: row.modelData.app ?? "" }
          Icon { visible: !!row.modelData.icon; name: row.modelData.icon ?? ""; size: 26; Layout.preferredWidth: 34; color: Theme.accent }
          ColumnLayout {
            spacing: 0; Layout.fillWidth: true
            Txt { Layout.fillWidth: true; text: row.modelData.name; font.weight: Font.Medium }
            Txt { Layout.fillWidth: true; visible: text; text: row.modelData.sub ?? ""; step: -3; color: Theme.dim }
          }
        }
        MouseArea { anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onPositionChanged: list.currentIndex = row.index; onClicked: root.run(row.modelData) }
      }
    }
  }
}
