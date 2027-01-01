pragma Singleton
import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io

// Files that are being downloaded, by the unfinished files browsers keep in the downloads folder. How big one will get isn't
// written anywhere, so there is a size and a speed, but no percentage. The folder reports new files by itself, and sizes are
// only looked at while one grows. Nothing happens without `users`.
Singleton {
  id: root
  property int users: 0
  property bool held: false              // its panel is open, so finished ones stay listed
  property string dir: ""
  property var list: []                  // [{ file, name, size, rate }]
  property var done: []                  // just finished: [{ name, path, at }]
  readonly property bool busy: list.length > 0
  readonly property real rate: list.reduce((a, d) => a + d.rate, 0)
  function size(b) { return b >= 1e9 ? (b / 1e9).toFixed(2) + " GB" : b >= 1e6 ? (b / 1e6).toFixed(1) + " MB" : Math.round(b / 1e3) + " kB" }
  function speed(b) { return size(b) + "/s" }

  readonly property var ends: /\.(crdownload|opdownload|part|partial|download)$/i
  Process { running: root.users > 0 && !root.dir; command: ["sh", "-c", "d=$(xdg-user-dir DOWNLOAD 2>/dev/null); [ -d \"$d\" ] && [ \"$d\" != \"$HOME\" ] || d=$HOME/Downloads; printf %s \"$d\""]; stdout: StdioCollector { onStreamFinished: root.dir = text } }
  FolderListModel {
    id: waiting
    folder: root.users > 0 && root.dir ? "file://" + root.dir.split("/").map(encodeURIComponent).join("/") : "file:///var/empty"
    showDirs: false; nameFilters: ["*.crdownload", "*.opdownload", "*.part", "*.partial", "*.download"]
    onCountChanged: root.look()
    onStatusChanged: if (status === FolderListModel.Ready) root.look()
  }
  onUsersChanged: if (!users) { list = []; done = []; seen = ({}) }
  function look() { if (users > 0 && dir && !ls.running) ls.running = true; else if (ls.running) again = true }
  property bool again: false
  property var seen: ({})                // file: { size, t, rate, grew, name, mtime }
  property var still: []                 // unfinished ones that don't grow: paused, or left behind
  Timer { interval: 1000; repeat: true; running: root.busy; onTriggered: root.look() }
  // One that goes on again tells so by changing.
  Variants { model: root.busy ? [] : root.still; FileView { required property string modelData; path: root.dir + "/" + modelData; preload: false; printErrors: false; watchChanges: true; onFileChanged: root.look() } }
  Process {
    id: ls
    command: ["find", root.dir, "-maxdepth", "1", "-type", "f", "-printf", "%s\\t%T@\\t%f\\n"]
    stdout: StdioCollector { onStreamFinished: root.read(text) }
    onExited: if (root.again) { root.again = false; root.look() }
  }
  // Firefox puts the real name on an empty file beside the one it fills.
  function title(file, files) {
    const n = file.replace(ends, "")
    if (!/\.part$/i.test(file) || files.some((f) => f.name === n)) return /^Unconfirmed \d+$/.test(n) ? "Download" : n
    const end = n.slice(n.lastIndexOf("."))
    return files.find((f) => !f.size && f.name.endsWith(end))?.name ?? n
  }
  function read(text) {
    const now = Date.now(), files = text.split("\n").filter((l) => l).map((l) => { const f = l.split("\t"); return { size: +f[0], mtime: +f[1] * 1000, name: f.slice(2).join("\t") } })
    const next = {}, on = [], idle = [], ended = []
    for (const f of files) {
      if (!ends.test(f.name)) continue
      const old = seen[f.name], dt = old ? Math.max(0.2, (now - old.t) / 1000) : 1, grown = old ? f.size > old.size : now - f.mtime < 15000
      const rate = !old ? 0 : old.rate ? old.rate * 0.6 + Math.max(0, f.size - old.size) / dt * 0.4 : Math.max(0, f.size - old.size) / dt
      const s = next[f.name] = { size: f.size, t: now, rate: rate, grew: grown ? now : old?.grew ?? 0, name: old && old.name !== "Download" ? old.name : title(f.name, files), mtime: f.mtime }
      if (now - s.grew < 15000) on.push({ file: f.name, name: s.name, size: s.size, rate: now - s.grew < 3000 ? s.rate : 0 }); else idle.push(f.name)
    }
    for (const k in seen) {
      if (next[k]) continue
      const s = seen[k], fit = files.filter((f) => !ends.test(f.name) && f.size > 0 && f.size >= s.size && f.mtime >= s.mtime - 2000)
      const f = fit.find((x) => x.name === s.name) ?? fit.sort((a, b) => b.mtime - a.mtime)[0]      // none: it was cancelled
      if (f) ended.push({ name: f.name, path: dir + "/" + f.name, at: now })
    }
    seen = next; list = on
    if (JSON.stringify(idle) !== JSON.stringify(still)) still = idle
    if (ended.length) { done = ended.concat(done.filter((d) => !ended.some((e) => e.path === d.path))).slice(0, 5); gone.restart() }
  }
  Timer { id: gone; interval: 8000; onTriggered: if (root.held) restart(); else root.done = [] }
}
