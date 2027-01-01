import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import qs.core
import qs.services
import qs.ui
import "../core/Schema.js" as Schema

// The app launcher.
// Empty: your apps, the ones you use most first. Typing: results on the left, the chosen one up close on the right.
// Start with ">" to run a command, ";" for clipboard history, ":" for emoji, "@" to translate, "/" to find files.
Item {
  id: root
  required property var bar
  readonly property var c: Cfg.o.launcher
  readonly property int fieldH: 60
  readonly property bool listStyle: c.style === "list"
  readonly property int tile: c.size + (c.names ? 56 : 30)
  readonly property int listRow: Math.max(52, c.size + 16)
  readonly property int listGap: 4
  readonly property int listShown: Math.max(1, Math.min(c.rows, shownApps.length))
  readonly property int inner: listStyle ? c.width : Math.max(560, c.columns * (c.size + 60))
  readonly property int stripH: !q && !c.groups ? 0 : 40
  readonly property bool hasHero: !!c.hero && (c.hero !== "custom" || ((c.heroImage ?? "").trim() !== ""))
  readonly property string heroSource: {
    if (c.hero === "wallpaper") return Walls.still ? "file://" + Walls.still : ""
    if (c.hero === "custom") { const p = (c.heroImage ?? "").trim(); if (p) return /^(file|https?):\/\//.test(p) ? p : "file://" + Cfg.path(p) }
    return ""
  }
  readonly property int heroShift: hasHero ? c.heroHeight + 10 : 0
  readonly property bool listing: q.trim() !== "" && kind !== "emoji"
  implicitWidth: inner + 32
  implicitHeight: fieldH + heroShift + stripH + 36 + (listing ? Math.max(!c.preview ? 120 : Math.max(250 + 40 * extras, closeUp.implicitHeight + 22), Math.min(c.rows * tile, results.length * 58 + 8))
    : kind === "emoji" ? Math.min(6, Math.max(2, Math.ceil(results.length / Math.floor(inner / 56)))) * 56 + 8
    : listStyle ? listShown * listRow + (listShown - 1) * listGap
    : Math.max(1, Math.min(c.rows, Math.ceil(shownApps.length / c.columns))) * tile)
  readonly property int extras: Math.min(3, results[list.currentIndex]?.entry?.actions.length ?? 0)      // the chosen app's own shortcuts
  onCChanged: if (!c.groups) group = ""

  // ---- groups ----
  property string group: ""
  property bool alt: false
  readonly property var groups: [["", "All", []], ["games", "Games", ["Game"]], ["web", "Internet", ["Network"]], ["code", "Code", ["Development"]], ["media", "Media", ["AudioVideo", "Audio", "Video", "Graphics"]], ["office", "Office", ["Office"]], ["system", "System", ["System", "Settings", "Utility"]]]
    .filter((g) => !g[0] || all.some((a) => a.categories.some((x) => g[2].includes(x))))
  readonly property var shownApps: { const g = c.groups ? groups.find((x) => x[0] === group) : null; return g && g[0] ? all.filter((a) => a.categories.some((x) => g[2].includes(x))) : all }
  function start(a) { const u = Object.assign({}, used); u[a.id] = (u[a.id] ?? 0) + 1; Cfg.set("used", u); a.execute() }
  function pinned(a) { return Cfg.o.dock.pinned.includes(a.id) }
  function pin(a) { Cfg.set("dock.pinned", pinned(a) ? Cfg.o.dock.pinned.filter((x) => x !== a.id) : Cfg.o.dock.pinned.concat([a.id])) }
  function stepApp(by) {
    if (!shownApps.length) return
    const i = Math.max(0, Math.min(shownApps.length - 1, appList.currentIndex + by))
    appList.currentIndex = i
    appList.positionViewAtIndex(i, ListView.Contain)
  }
  function resetApps() { grid.currentIndex = 0; appList.currentIndex = 0 }
  function move(by) {
    if (listing) {
      if (!results.length) return
      list.currentIndex = Math.max(0, Math.min(results.length - 1, list.currentIndex + by))
      list.positionViewAtIndex(list.currentIndex, ListView.Contain)
    } else if (kind === "emoji") {
      if (!results.length) return
      if (by > 0) faces.moveCurrentIndexDown(); else faces.moveCurrentIndexUp()
      faces.positionViewAtIndex(faces.currentIndex, GridView.Contain)
    } else if (listStyle) stepApp(by)
    else {
      if (!shownApps.length) return
      if (by > 0) grid.moveCurrentIndexDown(); else grid.moveCurrentIndexUp()
      grid.positionViewAtIndex(grid.currentIndex, GridView.Contain)
    }
  }
  function pick(i) {
    if (listing) { if (i >= results.length) return; list.currentIndex = i; go() }
    else if (kind === "emoji") { if (i >= results.length) return; faces.currentIndex = i; go() }
    else if (listStyle) { if (i >= shownApps.length) return; appList.currentIndex = i; go() }
    else { if (i >= shownApps.length) return; grid.currentIndex = i; go() }
  }

  readonly property var all: DesktopEntries.applications.values.filter((a) => !a.noDisplay && !(c.hidden ?? []).includes(a.id)).sort((a, b) => {
    if (c.dockFirst) { const p = (x) => Cfg.o.dock.pinned.includes(x.id) ? 0 : 1, d = p(a) - p(b); if (d) return d }
    if (c.sort === "az") return a.name.localeCompare(b.name)
    if (c.sort === "za") return b.name.localeCompare(a.name)
    return (used[b.id] ?? 0) - (used[a.id] ?? 0) || a.name.localeCompare(b.name)
  })
  readonly property var used: Cfg.o.used      // how often you opened each app
  readonly property var toolModes: [["clipboard", "content_paste", "Clipboard", c.clipboard], ["emoji", "mood", "Emoji", c.emoji], ["translate", "translate", "Translate", c.translate]]
  readonly property var engines: ({ ddg: ["DuckDuckGo", "https://duckduckgo.com/?q="], google: ["Google", "https://www.google.com/search?q="], brave: ["Brave", "https://search.brave.com/search?q="], startpage: ["Startpage", "https://www.startpage.com/sp/search?query="], wikipedia: ["Wikipedia", "https://en.wikipedia.org/w/index.php?search="] })
  property string q: { const m = ({ clipboard: ";", emoji: ":", translate: "@" })[bar.mode]; return m && root.c[bar.mode] ? m : "" }
  property var clips: []
  property var emoji: []
  property var fileHits: []
  property bool fileBusy: false
  property int fileGen: 0
  readonly property string kind: q[0] === ";" && c.clipboard ? "clipboard" : q[0] === ":" && c.emoji ? "emoji" : q[0] === "@" && c.translate ? "translate" : q[0] === "/" && c.files ? "file" : ""
  readonly property string fileTerm: kind === "file" ? q.slice(1).trim() : ""
  onQChanged: { if (root.kind === "file") root.scheduleFiles(); else root.stopFiles() }
  // "@it good morning" turns into Italian; "@good morning" uses the language in Settings.
  property string turned: ""
  readonly property var ask: { const m = q.match(/^@(?:([a-z]{2}) )?(.+)$/i); return m && kind === "translate" ? [m[1] ?? Cfg.o.translate.to, m[2].trim()] : null }
  onAskChanged: { turned = ""; if (ask) wait.restart() }
  Timer { id: wait; interval: 450; onTriggered: { trans.running = false; if (root.ask) trans.running = true } }
  Process { id: trans; command: ["sh", "-c", "command -v trans >/dev/null || { echo \"Get 'Translate' in Akari Hello to translate\"; exit; }; trans -b -no-ansi -t \"$1\" -- \"$2\"", "sh", root.ask?.[0] ?? "", root.ask?.[1] ?? ""]; stdout: StdioCollector { onStreamFinished: root.turned = text.trim() } }
  onKindChanged: { if (kind === "clipboard") clipP.running = true; if (kind === "emoji" && !emoji.length) emojiP.running = true; if (kind !== "file") root.stopFiles() }
  Component.onCompleted: { if (kind === "clipboard") clipP.running = true; if (kind === "emoji") emojiP.running = true }
  function stopFiles() {
    root.fileGen++
    fileWait.stop()
    if (fileProc.running) fileProc.running = false
    root.fileHits = []
    root.fileBusy = false
  }
  function scheduleFiles() {
    root.fileGen++
    fileWait.stop()
    if (fileProc.running) fileProc.running = false
    root.fileHits = []
    const term = root.kind === "file" ? root.q.slice(1).trim() : ""
    root.fileBusy = term !== ""
    if (term) fileWait.restart()
  }
  function lookForFiles() {
    const term = root.kind === "file" ? root.q.slice(1).trim() : ""
    if (!term) { root.fileBusy = false; return }
    const safe = term.replace(/[*?\[\]\\]/g, (c) => "\\" + c)
    fileProc.gen = root.fileGen
    fileProc.command = ["find", Cfg.home, "-mindepth", "1", "(", "-type", "d", "-name", ".*", "-prune", ")", "-o", "(", "-type", "f", "-ipath", "*" + safe + "*", "-printf", "%y|%p\\n", ")"]
    fileProc.running = true
  }
  function readFiles(text) {
    const rows = []
    for (const line of text.split("\n")) {
      const i = line.indexOf("|"), path = i < 0 ? "" : line.slice(i + 1)
      if (!path) continue
      const cut = path.lastIndexOf("/"), name = path.slice(cut + 1), dir = path.slice(0, cut)
      const dot = name.lastIndexOf("."), ext = dot > 0 ? name.slice(dot + 1).toLowerCase() : ""
      const icon = /^(mp4|mkv|webm|mov|avi)$/.test(ext) ? "movie" : /^(mp3|flac|ogg|wav|m4a|opus)$/.test(ext) ? "music_note" : /^(zip|7z|gz|xz|zst|rar|tar)$/.test(ext) ? "folder_zip" : ext === "pdf" ? "picture_as_pdf" : /^(png|jpg|jpeg|webp|gif|bmp|svg)$/.test(ext) ? "image" : "draft"
      const shown = dir === Cfg.home ? "~" : dir.startsWith(Cfg.home + "/") ? "~" + dir.slice(Cfg.home.length) : dir
      rows.push({ name: name, sub: shown, icon: icon, reveal: dir, run: () => Sys.sh("xdg-open " + Sys.q(path)) })
      if (rows.length >= 50) break
    }
    root.fileHits = rows
  }
  Timer { id: fileWait; interval: 260; onTriggered: root.lookForFiles() }
  Process {
    id: fileProc
    property int gen: 0
    command: []
    stdout: StdioCollector { onStreamFinished: if (fileProc.gen === root.fileGen) root.readFiles(text) }
    onExited: if (fileProc.gen === root.fileGen) root.fileBusy = false
  }
  Process { id: clipP; command: ["cliphist", "-preview-width", "400", "list"]; stdout: StdioCollector { onStreamFinished: { root.clips = text.split("\n").filter((l) => l); const pics = root.clips.filter(root.isPic).slice(0, 40).map((l) => l.split("\t")[0]); if (pics.length) { thumbs.command = ["sh", "-c", "mkdir -p " + Sys.q(root.pics) + " && cd " + Sys.q(root.pics) + " && for i; do [ -s $i ] || cliphist decode $i > $i; done", "sh"].concat(pics); thumbs.running = true } } } }
  // Pictures you copied, unpacked where only you can read them and gone after a restart.
  readonly property string pics: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/akari-clips"
  property bool unpacked: false
  Process { id: thumbs; onExited: root.unpacked = true }
  Process {
    id: emojiP
    command: ["sed", "-n", "s/^.*; fully-qualified *# \\([^ ]*\\) E[0-9.]* \\(.*\\)$/\\1 \\2/p", "/usr/share/unicode/emoji/emoji-test.txt"]
    stdout: StdioCollector { onStreamFinished: root.emoji = text.split("\n").filter((l) => l).map((l) => { const i = l.indexOf(" "); return { c: l.slice(0, i), n: l.slice(i + 1) } }) }
  }
  // The clipboard history, then the favourites that have dropped out of it.
  property string clipGroup: ""
  property bool wiping: false      // the first click on "Clear" asks, the second one does it
  Timer { interval: 3000; running: root.wiping; onTriggered: root.wiping = false }
  readonly property var clipGroups: [["", "All"], ["star", "Favourites"], ["text", "Text"], ["link", "Links"], ["pic", "Pictures"]]
  function isPic(l) { return /^\d+\t\[\[ binary data .* \]\]$/.test(l) }
  function clipRow(text, line, pic, file, fav, more) {
    const t = text.trim(), link = !pic && /^(https?:\/\/|www\.)\S+$/i.test(t)
    return Object.assign({ name: pic ? "Picture" : t.replace(/\s+/g, " ").slice(0, 200), full: pic ? "" : text, sub: pic ? line.replace(/[\[\]]/g, "").replace("binary data", "").trim() : "", pic: pic ? file : "", fav: fav,
      sort: pic ? "pic" : link ? "link" : "text", link: link ? (/^www/i.test(t) ? "https://" + t : t) : "", icon: pic ? "image" : link ? "link" : "content_paste" }, more)
  }
  readonly property var clipRows: {
    if (kind !== "clipboard") return []
    const seen = [], rows = clips.map((l) => {
      const i = l.indexOf("\t"), id = l.slice(0, i), line = l.slice(i + 1), pic = isPic(l), fav = Clips.find(id, line, pic)
      if (fav) seen.push(fav.f)
      return clipRow(fav && !pic ? fav.text : line, line, pic, unpacked ? "file://" + pics + "/" + id : "", fav, {
        star: () => fav ? Clips.remove(fav) : Clips.add(id, line, pic),
        drop: () => { Sys.sh("printf %s " + Sys.q(l) + " | cliphist delete"); clips = clips.filter((x) => x !== l) },
        run: (paste) => Clips.give("cliphist decode " + Sys.q(id) + " | wl-copy", pic, paste) })
    })
    return rows.concat(Clips.all.filter((x) => !seen.includes(x.f)).map((x) => clipRow(x.text, x.line, x.pic, "file://" + Clips.dir + "/" + x.f, x, { star: () => { Clips.remove(x); clipAgain.restart() }, run: (paste) => Clips.use(x, paste) })))
  }
  Timer { id: clipAgain; interval: 300; onTriggered: if (root.kind === "clipboard") clipP.running = true }
  function wipeClips() { if (!wiping) { wiping = true; return } wiping = false; Clips.wipe(pics); unpacked = false; clips = []; list.currentIndex = 0 }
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
    if (kind === "translate") return ask ? [{ name: turned || "Translating…", sub: "Copy the " + ask[0].toUpperCase() + " version", icon: "translate", idle: !turned, run: () => { if (turned) Quickshell.clipboardText = turned } }] : [{ name: "Type something to translate", sub: "For example @it good morning", icon: "translate", idle: true, run: () => {} }]
    if (kind === "file") {
      if (!fileTerm) return [{ name: "Type a name to find files in your home folder", sub: "For example /notes", icon: "search", idle: true, run: () => {} }]
      if (!fileHits.length) return [{ name: fileBusy ? "Searching…" : "No files match", sub: fileBusy ? "In your home folder" : fileTerm, icon: "search", idle: true, run: () => {} }]
      return fileHits
    }
    if (kind) {
      const f = t.slice(1).trim(), none = (m, sub) => [{ name: m, sub: sub ?? "", icon: "info", idle: true, run: () => {} }]
      if (kind === "clipboard") {
        const hits = clipRows.filter((r) => (clipGroup === "" || (clipGroup === "star" ? !!r.fav : r.sort === clipGroup)) && (r.full || r.sub).toLowerCase().includes(f)).slice(0, 200)
        return hits.length ? hits : none(f ? "No matches" : clipGroup === "star" ? "No favourites yet" : "Nothing copied yet", clipGroup === "star" && !f ? "Ctrl + S keeps the chosen one" : "")
      }
      const hits = emoji.filter((e) => f.split(" ").every((w) => e.n.toLowerCase().includes(w))).slice(0, 300)
      return hits.length ? hits.map((e) => ({ name: e.n, emoji: e.c, run: (paste) => Clips.give("printf %s " + Sys.q(e.c) + " | wl-copy", false, paste) })) : none("No matches")
    }
    const out = [], n = c.calc && t ? sum(t) : null
    if (n !== null && n !== "") out.push({ name: String(n), sub: "Copy the result", icon: "calculate", run: () => Quickshell.clipboardText = String(n) })
    const rem = t ? Reminders.parse(q) : null
    if (rem) out.push({ name: "Remind me: " + rem.text, sub: rem.when, icon: "alarm_add", run: () => Reminders.add(rem.text, rem.at) })
    const apps = t ? all.map((a) => ({ a: a, r: Math.min(rank(a.name, t), 3 + rank(a.genericName + " " + a.keywords.join(" "), t)) })).filter((x) => x.r < 6).sort((x, y) => x.r - y.r).map((x) => x.a) : all
    for (const a of apps) out.push({ name: a.name, sub: a.genericName || a.comment, app: a.icon, entry: a, run: () => start(a) })
    if (t.length > 1) {
      const go = (id) => Sys.sh("qs -c akari ipc call shell page " + id), all = t.split(/\s+/), hit = (s) => { s = s.toLowerCase(); return all.every((w) => s.includes(w)) }
      if (c.windows) {
        const wins = ToplevelManager.toplevels.values.filter((w) => hit(w.title + " " + w.appId)).slice(0, 5).map((w) => ({ name: w.title || w.appId, sub: "Open window", app: Sys.iconFor(w.appId), run: () => w.activate() }))
        out.splice(n !== null && n !== "" ? 1 : 0, 0, ...wins)
      }
      if (c.actions) for (const a of Schema.ACTIONS) if ((a.ipc || a.cmd) && a.a !== "launcher" && hit(a.n)) out.push({ name: a.n, sub: "Action", icon: "bolt", run: () => Sys.sh("sleep 0.4; " + (a.ipc ? "qs -c akari ipc call shell " + a.ipc : a.cmd)) })
      if (c.settings) for (const p of Schema.PAGES) {
        if (hit(p.n)) out.push({ name: p.n, sub: "Settings", icon: p.icon, run: () => go(p.id) })
        for (const g of p.groups) for (const r of g.rows) if (hit(r.n)) out.push({ name: r.n, sub: "Settings, " + p.n, icon: p.icon, run: () => go(r.k) })
      }
    }
    if (t && !out.length) {
      if (c.web) { const e = root.engines[c.engine] ?? root.engines.ddg; out.push({ name: "Search " + e[0] + " for " + q, icon: "travel_explore", run: () => Qt.openUrlExternally(e[1] + encodeURIComponent(q)) }) }
      else out.push({ name: "No matches", icon: "info", run: () => {} })
    }
    return out
  }
  // What was copied goes into the window you were in, unless you only want to copy it.
  readonly property bool pastes: c.paste && (kind === "clipboard" || kind === "emoji")
  function run(r, copy) { if (r) { const p = pastes && !copy; bar.close(); r.run(p) } }
  function mode(m) { if (!root.c[m]) return; field.text = kind === m ? "" : ({ clipboard: ";", emoji: ":", translate: "@" })[m]; q = field.text; list.currentIndex = 0; faces.currentIndex = 0; field.input.forceActiveFocus(); field.input.cursorPosition = field.text.length }
  function go(copy) {
    if (listing) run(results[list.currentIndex], copy)
    else if (kind === "emoji") run(results[faces.currentIndex], copy)
    else if (listStyle) { const a = shownApps[appList.currentIndex]; if (a) { bar.close(); start(a) } }
    else { const a = shownApps[grid.currentIndex]; if (a) { bar.close(); start(a) } }
  }

  // A banner at the top: your wallpaper, or a picture of your own.
  ClippingRectangle {
    id: heroPic
    visible: root.hasHero
    anchors { top: parent.top; left: parent.left; right: parent.right; topMargin: 14; leftMargin: 16; rightMargin: 16 }
    height: root.c.heroHeight
    radius: Math.min(24, Theme.radius)
    color: Theme.card
    Image {
      id: heroImg
      anchors.fill: parent
      source: root.heroSource
      asynchronous: true
      fillMode: Image.PreserveAspectCrop
      sourceSize: Qt.size(1200, 480)
      opacity: status === Image.Ready ? 1 : 0
      Behavior on opacity { NumberAnimation { duration: Theme.ms(200) } }
    }
    Item {
      anchors.fill: parent
      visible: heroImg.status !== Image.Ready
      Icon { anchors.centerIn: parent; name: heroImg.status === Image.Error ? "broken_image" : "image"; size: 32; color: Theme.dim }
    }
  }

  Field {
    id: field
    anchors { top: parent.top; left: parent.left; right: tools.left; leftMargin: 16; rightMargin: 4; topMargin: 14 + root.heroShift }
    implicitHeight: 48
    icon: "search"; hint: root.c.calc ? "Search or type a sum" : "Search"; color: "transparent"; border.width: 0
    input.font.pixelSize: Theme.size + 2
    Component.onCompleted: { text = root.q; input.forceActiveFocus() }
    onEdited: (t) => { root.q = t; list.currentIndex = 0; faces.currentIndex = 0 }
    readonly property var area: root.kind === "emoji" ? faces : grid
    input.onActiveFocusChanged: if (!input.activeFocus) root.alt = false
    input.Keys.onPressed: (e) => {
      const a = (e.modifiers & Qt.AltModifier) !== 0, c = (e.modifiers & Qt.ControlModifier) !== 0
      if (e.key === Qt.Key_Alt || e.key === Qt.Key_AltGr || a) root.alt = true
      else root.alt = false
      if (a && e.key >= Qt.Key_1 && e.key <= Qt.Key_9) { root.pick(e.key - Qt.Key_1); e.accepted = true; return }
      if (root.kind === "clipboard" && c && (e.key === Qt.Key_S || e.key === Qt.Key_Delete)) { const r = found.r; if (e.key === Qt.Key_S) r?.star?.(); else r?.drop?.(); e.accepted = true; return }
      if (c && (e.key === Qt.Key_J || e.key === Qt.Key_N)) { root.move(1); e.accepted = true; return }
      if (c && (e.key === Qt.Key_K || e.key === Qt.Key_P)) { root.move(-1); e.accepted = true; return }
    }
    input.Keys.onReleased: (e) => { if (e.key === Qt.Key_Alt || e.key === Qt.Key_AltGr) root.alt = false }
    input.Keys.onDownPressed: root.listing ? list.incrementCurrentIndex() : root.kind === "emoji" ? faces.moveCurrentIndexDown() : root.listStyle ? root.stepApp(1) : grid.moveCurrentIndexDown()
    input.Keys.onUpPressed: root.listing ? list.decrementCurrentIndex() : root.kind === "emoji" ? faces.moveCurrentIndexUp() : root.listStyle ? root.stepApp(-1) : grid.moveCurrentIndexUp()
    input.Keys.onLeftPressed: (e) => { if (root.listing || (root.listStyle && root.kind !== "emoji")) e.accepted = false; else area.moveCurrentIndexLeft() }
    input.Keys.onRightPressed: (e) => { if (root.listing || (root.listStyle && root.kind !== "emoji")) e.accepted = false; else area.moveCurrentIndexRight() }
    input.Keys.onTabPressed: { if (root.kind === "clipboard") { root.clipGroup = root.clipGroups[(root.clipGroups.findIndex((g) => g[0] === root.clipGroup) + 1) % root.clipGroups.length][0]; list.currentIndex = 0; return } if (root.q || !root.c.groups) return; const i = root.groups.findIndex((g) => g[0] === root.group); root.group = root.groups[(i + 1) % root.groups.length][0]; root.resetApps() }
    input.Keys.onReturnPressed: (e) => root.go((e.modifiers & Qt.ShiftModifier) !== 0)
    input.Keys.onEscapePressed: { if (root.q) { text = ""; root.q = "" } else root.bar.close() }
  }
  Row {
    id: tools
    anchors { right: parent.right; rightMargin: 12; verticalCenter: field.verticalCenter }
    spacing: 2
    Repeater {
      model: root.toolModes.filter((t) => t[3])
      Btn { required property var modelData; h: 36; flat: root.kind !== modelData[0]; on: root.kind === modelData[0]; icon: modelData[1]; Accessible.name: modelData[2]; onClicked: root.mode(modelData[0]) }
    }
  }

  // Groups, or what you're looking through.
  Item {
    id: strip
    anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: root.fieldH + 6 + root.heroShift; leftMargin: 16; rightMargin: 16 }
    height: root.stripH
    Row {
      spacing: 6; visible: root.kind === "clipboard" || !root.q && root.c.groups
      Repeater {
        model: root.kind === "clipboard" ? root.clipGroups : root.groups
        Rectangle {
          id: chip
          required property var modelData
          readonly property bool here: (root.kind === "clipboard" ? root.clipGroup : root.group) === modelData[0]
          width: ct.implicitWidth + (here ? 36 : 28); height: 36; radius: here ? 12 : 18; color: here ? Theme.accent : cm.containsMouse ? Theme.high : Theme.card
          Behavior on radius { Move { base: 300 } }
          Behavior on width { Move { base: 300 } }
          Behavior on color { ColorAnimation { duration: Theme.ms(160) } }
          Txt { id: ct; anchors.centerIn: parent; text: chip.modelData[1]; step: -1; weight: chip.here ? Font.Bold : Font.Medium; color: chip.here ? Theme.ink : Theme.fg }
          MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { if (root.kind === "clipboard") { root.clipGroup = chip.modelData[0]; list.currentIndex = 0 } else { root.group = chip.modelData[0]; root.resetApps() } field.input.forceActiveFocus() } }
        }
      }
    }
    Btn { visible: root.kind === "clipboard" && root.clips.length > 0; anchors.right: parent.right; h: 36; flat: !root.wiping; danger: root.wiping; icon: "delete_sweep"; text: root.wiping ? "Clear?" : ""; Accessible.name: "Clear the history, but keep favourites"; onClicked: { root.wipeClips(); field.input.forceActiveFocus() } }
    Txt { visible: !!root.q && root.kind !== "clipboard"; anchors.verticalCenter: parent.verticalCenter; x: 6; step: -1; weight: Font.Bold; color: Theme.accent; text: ({ emoji: "Emoji", translate: "Translate", file: "Files" })[root.kind] ?? (root.results.length === 1 ? "1 result" : root.results.length + " results") }
  }

  // Every app. The shape behind the chosen one glides from app to app.
  GridView {
    id: grid
    enabled: !root.q && !root.listStyle
    visible: opacity > 0; opacity: root.q || root.listStyle ? 0 : 1
    Behavior on opacity { NumberAnimation { duration: Theme.ms(140) } }
    anchors { left: parent.left; right: parent.right; top: strip.bottom; bottom: parent.bottom; leftMargin: 16; rightMargin: 16; topMargin: 8; bottomMargin: 6 }
    clip: true; boundsBehavior: Flickable.StopAtBounds
    cellWidth: Math.floor(width / root.c.columns); cellHeight: root.tile
    model: root.shownApps
    highlightMoveDuration: Theme.ms(260)
    highlight: Item {
      MShape { anchors.horizontalCenter: parent.horizontalCenter; y: 2; size: root.c.size + 26; color: Theme.primaryC; turn: grid.currentIndex * 40; Behavior on turn { Move { base: 500 } } }
    }
    delegate: Item {
      id: app
      required property var modelData
      required property int index
      readonly property bool here: GridView.isCurrentItem
      width: grid.cellWidth; height: grid.cellHeight
      AppIcon { anchors.horizontalCenter: parent.horizontalCenter; y: 15; size: root.c.size; icon: app.modelData.icon; scale: am.pressed ? 0.88 : app.here ? 1.08 : 1; Behavior on scale { Move { base: 260 } } }
      Txt { visible: root.c.names; anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 4; bottomMargin: 6 } horizontalAlignment: Text.AlignHCenter; text: app.modelData.name; step: -2; weight: app.here ? Font.Bold : Font.Normal }
      Icon { visible: root.pinned(app.modelData) && am.containsMouse; name: "keep"; on: true; size: 14; color: Theme.dim; anchors { right: parent.right; top: parent.top; margins: 10 } }
      KeyNum { visible: root.alt && app.index < 9; n: app.index + 1; anchors { top: parent.top; left: parent.left; topMargin: 6; leftMargin: 6 } z: 2 }
      MouseArea {
        id: am
        anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton; cursorShape: Qt.PointingHandCursor
        onPositionChanged: grid.currentIndex = app.index
        onClicked: (e) => { if (e.button === Qt.RightButton) { field.text = app.modelData.name; root.q = field.text; list.currentIndex = 0 } else { grid.currentIndex = app.index; root.go() } }
      }
    }
  }

  // Every app as a row, with its description and a mark when it is pinned.
  ListView {
    id: appList
    enabled: !root.q && root.listStyle
    visible: opacity > 0; opacity: root.q || !root.listStyle ? 0 : 1
    Behavior on opacity { NumberAnimation { duration: Theme.ms(140) } }
    anchors { left: parent.left; right: parent.right; top: strip.bottom; bottom: parent.bottom; leftMargin: 16; rightMargin: 16; topMargin: 8; bottomMargin: 22 }
    clip: true; boundsBehavior: Flickable.StopAtBounds
    spacing: root.listGap
    model: root.shownApps
    highlightMoveDuration: Theme.ms(260); highlightResizeDuration: 0
    highlight: Rectangle { radius: 20; color: Theme.secondC }
    delegate: Item {
      id: appRow
      required property var modelData
      required property int index
      readonly property bool here: ListView.isCurrentItem
      width: appList.width; height: root.listRow
      Item {
        id: rowLead
        anchors { left: parent.left; verticalCenter: parent.verticalCenter; leftMargin: 12 }
        width: root.c.size; height: root.c.size
        AppIcon { anchors.centerIn: parent; size: root.c.size; icon: appRow.modelData.icon; scale: rowMa.pressed ? 0.88 : appRow.here ? 1.06 : 1; Behavior on scale { Move { base: 260 } } }
        KeyNum { visible: root.alt && appRow.index < 9; n: appRow.index + 1; anchors { left: parent.left; top: parent.top; leftMargin: -7; topMargin: -7 } z: 2 }
      }
      Column {
        anchors { left: rowLead.right; right: keep.left; leftMargin: 14; rightMargin: 8; verticalCenter: parent.verticalCenter }
        spacing: 1
        Txt { width: parent.width; text: appRow.modelData.name; weight: appRow.here ? Font.Bold : Font.Medium; maximumLineCount: 1 }
        Txt { width: parent.width; visible: !!text; text: appRow.modelData.genericName || appRow.modelData.comment || ""; step: -3; color: Theme.dim; maximumLineCount: 1 }
      }
      Icon { id: keep; visible: root.pinned(appRow.modelData); anchors { right: parent.right; verticalCenter: parent.verticalCenter; rightMargin: 16 } name: "keep"; on: true; size: 16; color: Theme.dim }
      MouseArea {
        id: rowMa
        anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton; cursorShape: Qt.PointingHandCursor
        onPositionChanged: appList.currentIndex = appRow.index
        onClicked: (e) => { if (e.button === Qt.RightButton) { field.text = appRow.modelData.name; root.q = field.text; list.currentIndex = 0 } else { appList.currentIndex = appRow.index; root.go() } }
      }
    }
  }

  // Emoji.
  GridView {
    id: faces
    visible: root.kind === "emoji"
    anchors.fill: grid
    clip: true; boundsBehavior: Flickable.StopAtBounds
    cellWidth: Math.floor(width / Math.floor(width / 56)); cellHeight: 56
    model: visible ? root.results : []
    highlightMoveDuration: Theme.ms(200)
    highlight: Item { MShape { anchors.centerIn: parent; size: 54; color: Theme.primaryC } }
    delegate: Item {
      id: face
      required property var modelData
      required property int index
      width: faces.cellWidth; height: faces.cellHeight
      Text { anchors.centerIn: parent; text: face.modelData.emoji ?? ""; font.pixelSize: 28 }
      Txt { visible: !face.modelData.emoji; x: 8; anchors.verticalCenter: parent.verticalCenter; text: face.modelData.name; color: Theme.dim; width: faces.width - 16 }
      KeyNum { visible: root.alt && face.index < 9; n: face.index + 1; anchors { left: parent.left; top: parent.top; leftMargin: 2; topMargin: 2 } z: 2 }
      MouseArea { anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onPositionChanged: faces.currentIndex = face.index; onClicked: root.run(face.modelData) }
    }
  }

  // Results, with the chosen one up close.
  Item {
    id: found
    visible: root.listing
    anchors.fill: grid
    readonly property var r: root.results[list.currentIndex] ?? null
    readonly property int side: !root.c.preview ? 0 : root.listStyle ? Math.max(236, Math.round(root.inner * 0.36)) : 236
    ListView {
      id: list
      anchors { left: parent.left; top: parent.top; bottom: parent.bottom; right: parent.right; rightMargin: found.side ? found.side + 12 : 0 }
      // Results made anew (thumbnails are ready, something was starred) put a ListView back at the top, and Enter would take the
      // wrong one. `last` is a step behind, so it still knows the place. A new search goes to the top by itself.
      property int last: 0
      function note() { last = Math.max(0, currentIndex) }
      onCurrentIndexChanged: Qt.callLater(note)
      onModelChanged: if (last > 0 && count > 0) { currentIndex = Math.min(last, count - 1); positionViewAtIndex(currentIndex, ListView.Contain) }
      clip: true; model: root.listing ? root.results : []; spacing: 2; boundsBehavior: Flickable.StopAtBounds
      highlightMoveDuration: Theme.ms(200); highlightResizeDuration: 0
      highlight: Rectangle { radius: 20; color: Theme.secondC }
      delegate: Item {
        id: row
        required property var modelData
        required property int index
        width: list.width; height: 56
        Item {
          id: foundLead
          x: 10; width: 38; height: 38; anchors.verticalCenter: parent.verticalCenter
          AppIcon { visible: !row.modelData.icon; anchors.centerIn: parent; size: 34; icon: row.modelData.app ?? "" }
          Icon { visible: !!row.modelData.icon; anchors.centerIn: parent; name: row.modelData.icon ?? ""; size: 24; color: Theme.accent }
        }
        Column {
          anchors { left: foundLead.right; right: parent.right; leftMargin: 12; rightMargin: row.modelData.fav ? 38 : 14; verticalCenter: parent.verticalCenter }
          Txt { width: parent.width; text: row.modelData.name; weight: Font.Medium; maximumLineCount: 1 }
          Txt { width: parent.width; visible: text; text: row.modelData.sub ?? ""; step: -3; color: Theme.dim }
        }
        Icon { visible: !!row.modelData.fav; anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } name: "star"; on: true; size: 16; color: Theme.accent }
        MouseArea { anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onPositionChanged: list.currentIndex = row.index; onClicked: root.run(row.modelData) }
        KeyNum { visible: root.alt && row.index < 9; n: row.index + 1; anchors { left: parent.left; top: parent.top; leftMargin: 2; topMargin: 2 } z: 2 }
      }
    }
    Rectangle {
      visible: found.side > 0 && !!found.r
      anchors { right: parent.right; top: parent.top; bottom: parent.bottom; bottomMargin: 10 }
      width: found.side; radius: 28; color: Theme.card; clip: true
      ColumnLayout {
        id: closeUp      // the launcher grows with it, see implicitHeight
        anchors { fill: parent; margins: 14 }
        spacing: 6
        Item {
          visible: !found.r?.pic && !found.r?.full
          Layout.alignment: Qt.AlignHCenter; Layout.topMargin: 4; implicitWidth: 104; implicitHeight: 104
          MShape { anchors.fill: parent; color: Theme.primaryC; turn: list.currentIndex * 40; Behavior on turn { Move { base: 500 } } }
          AppIcon { visible: !found.r?.icon; anchors.centerIn: parent; size: 58; icon: found.r?.app ?? "" }
          Icon { visible: !!found.r?.icon; anchors.centerIn: parent; name: found.r?.icon ?? ""; on: true; size: 48; color: Theme.primaryInk }
        }
        ClippingRectangle { visible: !!found.r?.pic; Layout.fillWidth: true; implicitHeight: 140; radius: 18; color: Theme.high; Image { anchors.fill: parent; source: found.r?.pic ?? ""; fillMode: Image.PreserveAspectFit; sourceSize.width: 480; asynchronous: true } }
        Txt { visible: !found.r?.full; Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; text: found.r?.name ?? ""; step: 2; weight: Font.Bold; wrapMode: Text.Wrap; maximumLineCount: root.kind === "translate" ? 12 : 2 }
        Txt { visible: !!found.r?.full; Layout.fillWidth: true; Layout.fillHeight: true; verticalAlignment: Text.AlignTop; text: found.r?.full ?? ""; step: -1; wrapMode: Text.WrapAnywhere; maximumLineCount: 11 }
        Txt { visible: !!text; Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; text: found.r?.entry?.comment || found.r?.sub || ""; step: -2; color: Theme.dim; wrapMode: Text.Wrap; maximumLineCount: 2 }
        // The app's own shortcuts, such as a new private window.
        Repeater {
          model: (found.r?.entry?.actions ?? []).slice(0, 3)
          Btn { required property var modelData; Layout.fillWidth: true; h: 34; text: modelData.name; onClicked: { root.bar.close(); modelData.execute() } }
        }
        Item { Layout.fillHeight: true; visible: !found.r?.full }
        RowLayout {
          visible: !found.r?.idle      // a hint has nothing to copy or open
          Layout.fillWidth: true; spacing: 6
          Btn { Layout.fillWidth: true; h: 40; on: true; text: found.r?.entry ? "Open" : root.pastes ? "Paste" : root.kind === "clipboard" || root.kind === "translate" ? "Copy" : "Go"; onClicked: root.run(found.r) }
          Btn { visible: root.pastes; h: 40; icon: "content_copy"; Accessible.name: "Only copy"; onClicked: root.run(found.r, true) }
          Btn { visible: !!found.r?.reveal; h: 40; icon: "folder_open"; text: "Folder"; Accessible.name: "Show in folder"; onClicked: { root.bar.close(); Sys.sh("xdg-open " + Sys.q(found.r.reveal)) } }
          Btn { visible: !!found.r?.entry; h: 40; readonly property bool held: !!found.r?.entry && root.pinned(found.r.entry); on: held; square: held; icon: "keep"; Accessible.name: "Keep in the dock"; onClicked: root.pin(found.r.entry) }
          Btn { visible: !!found.r?.link; h: 40; icon: "open_in_new"; Accessible.name: "Open the link"; onClicked: { const u = found.r.link; root.bar.close(); Qt.openUrlExternally(u) } }
          Btn { visible: !!found.r?.star; h: 40; on: !!found.r?.fav; square: on; icon: "star"; Accessible.name: on ? "Remove from favourites" : "Add to favourites"; onClicked: { found.r.star(); field.input.forceActiveFocus() } }
          Btn { visible: !!found.r?.drop; h: 40; icon: "delete"; Accessible.name: "Forget this"; onClicked: found.r.drop() }
        }
      }
    }
  }
}
