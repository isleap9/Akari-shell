import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import "Schema.js" as Schema

// Apps, open windows, shell actions, settings, sums and commands. Start with ">" to run a command, ";" for clipboard history, ":" for emoji, "@" to translate.
Item {
  id: root
  required property var bar
  readonly property bool wide: !bar.vertical                        // a search pill with the workspaces under it
  readonly property bool cards: wide && !bar.merges && !bar.flush    // floating next to the bar, so it needs its own background
  readonly property int cell: Math.min(230, Math.round((bar.spare - 60) / 5.1))
  implicitWidth: wide ? Math.max(600, spaces.implicitWidth + 24) : 440
  implicitHeight: wide ? 64 + 10 + (q ? Math.min(540, 24 + results.length * 62) : spaces.implicitHeight + 24) : 540
  Rectangle { visible: root.cards; width: 480; height: 64; radius: 32; color: Theme.bg; anchors.horizontalCenter: parent.horizontalCenter; border.width: Cfg.o.look.border ? 1 : 0; border.color: Theme.faint }
  Rectangle {
    visible: root.wide; anchors.horizontalCenter: parent.horizontalCenter
    y: 74; width: root.q ? 600 : spaces.implicitWidth + 24; height: parent.height - 74; radius: Theme.radius; color: root.cards ? Theme.bg : "transparent"
    border.width: root.cards && Cfg.o.look.border ? 1 : 0; border.color: Theme.faint
    Behavior on width { Move { base: 320 } }
    clip: true
    Spaces { id: spaces; bar: root.bar; cell: root.cell; x: 12; y: 12; visible: root.wide && !root.q; opacity: visible ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Theme.ms(180) } } }
  }
  readonly property var all: DesktopEntries.applications.values.filter((a) => !a.noDisplay).sort((a, b) => a.name.localeCompare(b.name))
  property string q: ({ clipboard: ";", emoji: ":" })[bar.mode] ?? ""
  property var clips: []
  property var emoji: []
  readonly property string kind: q[0] === ";" ? "clipboard" : q[0] === ":" ? "emoji" : q[0] === "@" ? "translate" : ""
  // "@it good morning" turns into Italian; "@good morning" uses the language in Settings.
  property string turned: ""
  readonly property var ask: { const m = q.match(/^@(?:([a-z]{2}) )?(.+)$/i); return m && kind === "translate" ? [m[1] ?? Cfg.o.translate.to, m[2].trim()] : null }
  onAskChanged: { turned = ""; if (ask) wait.restart() }
  Timer { id: wait; interval: 450; onTriggered: { trans.running = false; if (root.ask) trans.running = true } }
  Process { id: trans; command: ["sh", "-c", "command -v trans >/dev/null || { echo 'Install translate-shell to translate'; exit; }; trans -b -no-ansi -t \"$1\" -- \"$2\"", "sh", root.ask?.[0] ?? "", root.ask?.[1] ?? ""]; stdout: StdioCollector { onStreamFinished: root.turned = text.trim() } }
  onKindChanged: { if (kind === "clipboard") clipP.running = true; if (kind === "emoji" && !emoji.length) emojiP.running = true }
  Component.onCompleted: { if (kind === "clipboard") clipP.running = true; if (kind === "emoji") emojiP.running = true }
  Process { id: clipP; command: ["cliphist", "list"]; stdout: StdioCollector { onStreamFinished: { root.clips = text.split("\n").filter((l) => l); const pics = root.clips.filter((l) => l.includes("[[ binary data")).slice(0, 40).map((l) => l.split("\t")[0]); if (pics.length) { thumbs.command = ["sh", "-c", "mkdir -p " + Sys.q(root.pics) + " && cd " + Sys.q(root.pics) + " && for i; do [ -s $i ] || cliphist decode $i > $i; done", "sh"].concat(pics); thumbs.running = true } } } }
  // Pictures you copied, unpacked where only you can read them and gone after a restart.
  readonly property string pics: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/akari-clips"
  property bool unpacked: false
  Process { id: thumbs; onExited: root.unpacked = true }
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
    if (kind === "translate") return ask ? [{ name: turned || "Translating…", sub: "Copy the " + ask[0].toUpperCase() + " version", icon: "translate", run: () => Quickshell.clipboardText = turned }] : [{ name: "Type something to translate", sub: "Start with a language to choose it: @it good morning", icon: "translate", run: () => {} }]
    if (kind) {
      const f = t.slice(1).trim(), none = (m) => [{ name: m, icon: "info", run: () => {} }]
      if (kind === "clipboard") {
        const hits = clips.filter((l) => l.toLowerCase().includes(f)).slice(0, 200)
        return hits.length ? hits.map((l) => { const i = l.indexOf("\t"), id = l.slice(0, i), pic = l.includes("[[ binary data"); return { name: pic ? "Picture" : l.slice(i + 1).trim(), sub: pic ? l.slice(i + 1).replace(/[\[\]]/g, "").trim() : "", pic: pic && unpacked ? "file://" + pics + "/" + id : "", icon: pic ? "image" : "content_paste", drop: () => { Sys.sh("printf %s " + Sys.q(l) + " | cliphist delete"); clips = clips.filter((x) => x !== l) }, run: () => Sys.sh("cliphist decode " + Sys.q(id) + " | wl-copy") } }) : none("Nothing copied yet")
      }
      const hits = emoji.filter((e) => f.split(" ").every((w) => e.n.toLowerCase().includes(w))).slice(0, 300)
      return hits.length ? hits.map((e) => ({ name: e.n, emoji: e.c, run: () => Quickshell.clipboardText = e.c })) : none("No matches")
    }
    const out = [], n = t && sum(t)
    if (n !== null && n !== "") out.push({ name: String(n), sub: "Copy the result", icon: "calculate", run: () => Quickshell.clipboardText = String(n) })
    const apps = t ? all.map((a) => ({ a: a, r: Math.min(rank(a.name, t), 3 + rank(a.genericName + " " + a.keywords.join(" "), t)) })).filter((x) => x.r < 6).sort((x, y) => x.r - y.r).map((x) => x.a) : all
    for (const a of apps) out.push({ name: a.name, sub: a.genericName || a.comment, app: a.icon, run: () => a.execute() })
    if (t.length > 1) {
      const go = (id) => Sys.sh("qs -c akari ipc call shell page " + id), all = t.split(/\s+/), hit = (s) => { s = s.toLowerCase(); return all.every((w) => s.includes(w)) }
      const wins = ToplevelManager.toplevels.values.filter((w) => hit(w.title + " " + w.appId)).slice(0, 5).map((w) => ({ name: w.title || w.appId, sub: "Open window", app: Sys.iconFor(w.appId), run: () => w.activate() }))
      out.splice(n !== null && n !== "" ? 1 : 0, 0, ...wins)
      for (const a of Schema.ACTIONS) if ((a.ipc || a.cmd) && a.a !== "launcher" && hit(a.n)) out.push({ name: a.n, sub: "Action", icon: "bolt", run: () => Sys.sh("sleep 0.4; " + (a.ipc ? "qs -c akari ipc call shell " + a.ipc : a.cmd)) })
      for (const p of Schema.PAGES) {
        if (hit(p.n)) out.push({ name: p.n, sub: "Settings", icon: p.icon, run: () => go(p.id) })
        for (const g of p.groups) for (const r of g.rows) if (hit(r.n)) out.push({ name: r.n, sub: "Settings, " + p.n, icon: p.icon, run: () => go(p.id) })
      }
    }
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
      icon: "search"; hint: "Apps, sums, > run, ; clipboard, : emoji, @ translate"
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
          ClippingRectangle { visible: !!row.modelData.pic; implicitWidth: 84; implicitHeight: 50; radius: 10; color: Theme.high; Image { anchors.fill: parent; source: row.modelData.pic ?? ""; fillMode: Image.PreserveAspectCrop; sourceSize.width: 168; asynchronous: true } }
          Icon { visible: !!row.modelData.icon && !row.modelData.pic; name: row.modelData.icon ?? ""; size: 26; Layout.preferredWidth: 34; color: Theme.accent }
          ColumnLayout {
            spacing: 0; Layout.fillWidth: true
            Txt { Layout.fillWidth: true; text: row.modelData.name; weight: Font.Medium }
            Txt { Layout.fillWidth: true; visible: text; text: row.modelData.sub ?? ""; step: -3; color: Theme.dim }
          }
        }
        Ripple { area: rm; radius: 20; hover: 0 }
        MouseArea { id: rm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onPositionChanged: list.currentIndex = row.index; onClicked: root.run(row.modelData) }
        Btn { visible: !!row.modelData.drop && list.currentIndex === row.index; h: 36; flat: true; icon: "delete"; Accessible.name: "Forget this"; anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } onClicked: row.modelData.drop() }
      }
    }
  }
}
