import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "Schema.js" as Schema

// Apps, sums and commands. Start with ">" to run a command, ";" for clipboard history, ":" for emoji.
Item {
  id: root
  required property var bar
  readonly property bool wide: !bar.merges          // a search pill with the workspaces under it
  readonly property int cell: Math.min(230, Math.round((bar.width - 160) / 5.3))
  implicitWidth: wide ? Math.max(600, spaces.implicitWidth + 24) : 440
  implicitHeight: wide ? 64 + 10 + (q ? Math.min(540, 24 + results.length * 62) : spaces.implicitHeight + 24) : 540
  Rectangle { visible: root.wide; width: 480; height: 64; radius: 32; color: Theme.bg; anchors.horizontalCenter: parent.horizontalCenter; border.width: Cfg.o.look.border ? 1 : 0; border.color: Theme.faint }
  Rectangle {
    visible: root.wide; anchors.horizontalCenter: parent.horizontalCenter
    y: 74; width: root.q ? 600 : spaces.implicitWidth + 24; height: parent.height - 74; radius: Theme.radius; color: Theme.bg
    border.width: Cfg.o.look.border ? 1 : 0; border.color: Theme.faint
    Behavior on width { Move { base: 320 } }
    clip: true
    Spaces { id: spaces; bar: root.bar; cell: root.cell; x: 12; y: 12; visible: root.wide && !root.q; opacity: visible ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Theme.ms(180) } } }
  }
  readonly property var all: DesktopEntries.applications.values.filter((a) => !a.noDisplay).sort((a, b) => a.name.localeCompare(b.name))
  property string q: ({ clipboard: ";", emoji: ":" })[bar.mode] ?? ""
  property var clips: []
  property var emoji: []
  readonly property string kind: q[0] === ";" ? "clipboard" : q[0] === ":" ? "emoji" : ""
  onKindChanged: { if (kind === "clipboard") clipP.running = true; if (kind === "emoji" && !emoji.length) emojiP.running = true }
  Component.onCompleted: { if (kind === "clipboard") clipP.running = true; if (kind === "emoji") emojiP.running = true }
  Process { id: clipP; command: ["cliphist", "list"]; stdout: StdioCollector { onStreamFinished: root.clips = text.split("\n").filter((l) => l) } }
  Process {
    id: emojiP
    command: ["sed", "-n", "s/^.*; fully-qualified *# \\([^ ]*\\) E[0-9.]* \\(.*\\)$/\\1 \\2/p", "/usr/share/unicode/emoji/emoji-test.txt"]
    stdout: StdioCollector { onStreamFinished: root.emoji = text.split("\n").filter((l) => l).map((l) => { const i = l.indexOf(" "); return { c: l.slice(0, i), n: l.slice(i + 1) } }) }
  }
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
    if (kind) {
      const f = t.slice(1).trim(), none = (m) => [{ name: m, icon: "info", run: () => {} }]
      if (kind === "clipboard") {
        const hits = clips.filter((l) => l.toLowerCase().includes(f)).slice(0, 200)
        return hits.length ? hits.map((l) => { const i = l.indexOf("\t"), id = l.slice(0, i), pic = l.includes("[[ binary data"); return { name: pic ? "Picture" : l.slice(i + 1).trim(), sub: pic ? l.slice(i + 1).replace(/[\[\]]/g, "").trim() : "", icon: pic ? "image" : "content_paste", run: () => Sys.sh("cliphist decode " + Sys.q(id) + " | wl-copy") } }) : none("Nothing copied yet")
      }
      const hits = emoji.filter((e) => f.split(" ").every((w) => e.n.toLowerCase().includes(w))).slice(0, 300)
      return hits.length ? hits.map((e) => ({ name: e.n, emoji: e.c, run: () => Quickshell.clipboardText = e.c })) : none("No matches")
    }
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
    anchors { top: parent.top; bottom: parent.bottom; horizontalCenter: parent.horizontalCenter; margins: root.wide ? 6 : 16 }
    width: root.wide ? 600 : parent.width - 32
    spacing: root.wide ? 24 : 12
    Field {
      Layout.fillWidth: !root.wide; Layout.alignment: Qt.AlignHCenter | Qt.AlignTop; Layout.preferredWidth: root.wide ? 468 : -1; implicitHeight: root.wide ? 52 : 56
      icon: "search"; hint: "Apps, sums, > run, ; clipboard, : emoji"
      color: Theme.high; input.font.pixelSize: Theme.size + 1
      Component.onCompleted: { text = root.q; input.forceActiveFocus() }
      onEdited: (t) => { root.q = t; list.currentIndex = 0 }
      input.Keys.onDownPressed: list.incrementCurrentIndex()
      input.Keys.onUpPressed: list.decrementCurrentIndex()
      input.Keys.onReturnPressed: root.run(root.results[list.currentIndex])
      input.Keys.onEscapePressed: root.bar.close()
    }
    ListView {
      id: list
      Layout.fillWidth: true; Layout.fillHeight: true; Layout.margins: root.wide ? 8 : 0; Layout.topMargin: 0
      visible: !root.wide || root.q !== ""
      clip: true; model: root.results; spacing: 2
      highlightMoveDuration: Theme.ms(180); highlightResizeDuration: 0
      highlight: Rectangle { radius: 20; color: Theme.secondC }
      delegate: Item {
        id: row
        required property var modelData
        required property int index
        width: list.width; height: 60
        RowLayout {
          anchors { fill: parent; leftMargin: 12; rightMargin: 16 }
          spacing: 14
          Text { visible: !!row.modelData.emoji; text: row.modelData.emoji ?? ""; font.pixelSize: 26; Layout.preferredWidth: 34; horizontalAlignment: Text.AlignHCenter }
          AppIcon { visible: !row.modelData.icon && !row.modelData.emoji; size: 34; icon: row.modelData.app ?? "" }
          Icon { visible: !!row.modelData.icon; name: row.modelData.icon ?? ""; size: 26; Layout.preferredWidth: 34; color: Theme.accent }
          ColumnLayout {
            spacing: 0; Layout.fillWidth: true
            Txt { Layout.fillWidth: true; text: row.modelData.name; weight: Font.Medium }
            Txt { Layout.fillWidth: true; visible: text; text: row.modelData.sub ?? ""; step: -3; color: Theme.dim }
          }
        }
        Ripple { area: rm; radius: 20; hover: 0 }
        MouseArea { id: rm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onPositionChanged: list.currentIndex = row.index; onClicked: root.run(row.modelData) }
      }
    }
  }
}
