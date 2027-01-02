pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Cuts the person or character out of each wallpaper, so the clock can stand behind them (`desk.behind`). depth.sh runs depth.py,
// once for each picture: it takes a few seconds of the processor, and what it finds is kept in the cache.
Singleton {
  id: root
  readonly property bool wanted: Cfg.ready && Cfg.o.desk.behind
  readonly property bool on: wanted && ready
  readonly property string tool: Quickshell.shellDir + "/services/depth.sh"
  property var cuts: ({})              // picture: { file, grid }, or null when nothing stands out
  onWantedChanged: if (wanted) look()

  // ---- what it needs ----
  property bool known: false
  property bool programs: false
  property bool model: false
  readonly property bool ready: known && programs && model
  function look() { if (!state.running) state.running = true }
  Process {
    id: state
    command: [root.tool, "state"]
    stdout: StdioCollector { onStreamFinished: { const l = text.split("\n"); root.programs = l.includes("programs"); root.model = l.includes("model"); root.known = true } }
  }
  property bool checking: false
  property real got: 0                 // of the download, 0 to 1
  property string trouble: ""
  readonly property bool getting: get.running
  function fetch() { if (get.running) return; trouble = ""; got = 0; checking = false; get.stopped = false; get.running = true }
  function unfetch() { get.stopped = true; get.signal(2) }
  Process {
    id: get
    property bool stopped: false
    command: [root.tool, "get"]
    stdout: SplitParser { onRead: (l) => { const p = l.split(" "); root.checking = l === "checking"; if (p[0] === "at") root.got = p[1] / p[2] } }
    stderr: SplitParser { onRead: (l) => { if (!get.stopped) root.trouble = l.replace(/^curl: \(\d+\) /, "") } }
    onExited: root.look()
  }
  function drop() { cuts = {}; dropP.running = true }      // the cut-outs go too
  Process { id: dropP; command: [root.tool, "drop"]; onExited: root.look() }

  // ---- the pictures ----
  property int busy: 0
  Variants {
    model: root.on ? Quickshell.screens.map((s) => Walls.of(s.name)).filter((p, i, a) => p && !Walls.isVideo(p) && a.indexOf(p) === i) : []
    Process {
      required property string modelData
      running: true; command: [root.tool, "cut", modelData]
      property bool counted: false     // another wallpaper can end this one early, and then it never exits
      function count(on) { if (on !== counted) { counted = on; root.busy += on ? 1 : -1 } }
      onStarted: count(true)
      Component.onDestruction: count(false)
      stdout: StdioCollector { id: said }
      stderr: StdioCollector { id: woe }
      onExited: (code) => {
        count(false)
        if (code !== 0) { root.trouble = "This picture couldn't be read"; console.warn("The clock can't go behind", modelData, woe.text.trim().split("\n").pop()); return }
        let cut = null
        try { cut = JSON.parse(said.text) } catch (e) { }
        root.trouble = ""
        root.cuts = Object.assign({}, root.cuts, { [modelData]: cut })
      }
    }
  }
}
