pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
// How much of the Claude Code and OpenCode plans is used, from `akari ai usage`. Looked up every ten minutes while the bar shows
// it (`users`), after an answer in the chat, and when its panel opens.
Singleton {
  id: root
  property int users: 0
  property var found: ({})
  property real when: 0
  readonly property bool busy: run.running
  // [{ id, name, icon, limits: [{ name, used: percent, at }], top: the one the bar shows }], without those that have no limits
  readonly property var list: [["claude", "Claude Code", "asterisk"], ["opencode", "OpenCode", "code"]].filter((a) => found[a[0]]?.length).map((a) => {
    const l = found[a[0]], want = ({ short: "5 hours", week: "Week" })[Cfg.o.ai.usage]
    return { id: a[0], name: a[1], icon: a[2], limits: l, top: l.find((x) => x.name === want) ?? l.reduce((m, x) => x.used > m.used ? x : m) }
  })
  function ink(used) { return used >= 90 ? Theme.bad : used >= 75 ? Theme.warn : Theme.accent }
  function until(at) {
    if (!at) return ""
    const m = Math.round((at - Date.now()) / 60000)
    return m <= 0 ? "starting over" : m < 60 ? "resets in " + m + " min" : m < 1440 ? "resets in " + Math.floor(m / 60) + " h " + (m % 60) + " min" : "resets " + Qt.formatDateTime(new Date(at), "ddd d MMM HH:mm")
  }
  function fresh(seconds) { if (!run.running && Date.now() - when > seconds * 1000) run.running = true }      // looks again if what it knows is older than this
  onUsersChanged: if (users > 0) fresh(300)
  Timer { running: root.users > 0; interval: 600000; repeat: true; onTriggered: root.fresh(60) }
  Process {
    id: run
    command: [Sys.tool, "ai", "usage"]
    stdout: StdioCollector { onStreamFinished: {
      // One that doesn't answer keeps its last numbers.
      try { const n = JSON.parse(text), o = Object.assign({}, root.found); for (const k in n) if (n[k].length) o[k] = n[k]; root.found = o } catch (e) {}
      root.when = Date.now()
    } }
  }
}
