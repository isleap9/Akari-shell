pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.core
import "Strokes.js" as Strokes

// Dictation: hold the shortcut and talk, or press it once to start and once more to stop. What you said is typed into the
// window you are in. whisper.cpp does it on this PC, and services/dictate.sh runs it. The model takes about 1 GB of the graphics
// card's memory, so it is loaded when you start talking and let go of after a while.
Singleton {
  id: root
  readonly property var c: Cfg.o.dictate
  readonly property string tool: Quickshell.shellDir + "/services/dictate.sh"
  readonly property string dir: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/akari-dictation"

  readonly property string keys: Cfg.o.keys.find((b) => b.a === "dictate")?.k ?? ""

  // ---- what it needs ----
  property bool known: false           // looked for both
  property bool programs: false
  property bool model: false
  readonly property bool ready: programs && model
  function look() { if (!state.running) state.running = true }
  Process {
    id: state
    running: true; command: [root.tool, "state"]
    stdout: StdioCollector { onStreamFinished: { const l = text.split("\n"); root.programs = l.includes("programs"); root.model = l.includes("model"); root.known = true } }
  }
  property bool checking: false        // the download is in, and being compared with what it should be
  property real got: 0                 // of the download, 0 to 1
  property string trouble: ""          // why the download failed
  readonly property bool getting: get.running
  function fetch() { if (get.running) return; trouble = ""; got = 0; checking = false; get.stopped = false; get.running = true }
  function unfetch() { get.stopped = true; get.signal(2) }
  Process {
    id: get
    property bool stopped: false
    command: [root.tool, "get"]
    stdout: SplitParser { onRead: (l) => { const p = l.split(" "); root.checking = l === "checking"; if (p[0] === "at" && p[2] > 1e7) root.got = p[1] / p[2] } }
    stderr: SplitParser { onRead: (l) => { if (!get.stopped) root.trouble = l.replace(/^curl: \(\d+\) /, "") } }
    onExited: (code) => { root.look(); if (code === 0) root.warm() }
  }
  function drop() { cancel(); server.signal(9); dropP.running = true }
  Process { id: dropP; command: [root.tool, "drop"]; onExited: root.look() }

  // ---- talking ----
  property string phase: ""            // "listen", "write", or "" at rest
  readonly property bool busy: phase !== ""
  property string last: ""             // what you said last. Only kept here, so it is gone after a restart
  property string note: ""             // why nothing was typed
  property bool warned: false          // something went wrong a moment ago, for the icon in the bar
  property bool dry: false             // trying it out in the settings: nothing is typed
  property int shown: 0                // panels that show this
  property double since: 0
  property string target: ""
  property string file: ""
  signal away()                        // panels have to go, or they get the text
  function start(dry) {
    if (busy || Sys.locked || rec.running || write.running) return
    if (!ready) {
      look()
      Sys.sh("notify-send -a Dictation " + (programs ? "'Dictation needs its model' 'Download it in Settings, Audio, Dictation'" : "'Dictation is not installed' \"Get 'Dictation' in Akari Hello\""))
      return
    }
    Hyprland.refreshToplevels()
    warned = false; note = ""; root.dry = !!dry
    file = dir + "/" + Date.now() + ".wav"; since = Date.now(); phase = "listen"
    rec.keep = true; rec.command = [tool, "record", file]; rec.running = true
    load()
  }
  // People let go on their last word, so it listens a moment longer.
  function stop() { if (phase === "listen" && !tail.running) { Hyprland.refreshToplevels(); tail.start() } }
  function cancel() {
    if (!busy) return
    tail.stop(); rec.keep = false; rec.signal(2); write.signal(9)
    phase = ""; wipe()
  }
  function wipe() { if (file) Sys.sh("rm -rf " + Sys.q(file) + " " + Sys.q(file + ".d")) }
  function toggle(dry) { if (phase === "listen") stop(); else start(dry) }
  function fail(why) { phase = ""; note = why; warned = true; fade.restart() }
  function front() { return Hyprland.activeToplevel?.address ?? "" }

  // The shortcut. Held longer than a tap, it stops when you let go.
  property bool held: false
  function press() { if (phase === "listen") stop(); else { start(false); held = phase === "listen" } }
  function release() { if (held && Date.now() - since > 400) stop(); held = false }

  Timer { id: fade; interval: 5000; onTriggered: root.warned = false }
  Timer { id: tail; interval: 250; onTriggered: { root.target = root.front(); root.phase = "write"; rec.signal(2) } }
  // Nobody talks this long: it was forgotten.
  Timer { interval: 300000; running: root.phase === "listen"; onTriggered: root.stop() }
  Connections { target: Sys; function onLockedChanged() { if (Sys.locked) root.cancel() } }
  Process {
    id: rec
    property bool keep: true
    onExited: {
      if (!keep) { root.wipe(); return }
      if (root.phase === "listen") { tail.stop(); root.wipe(); root.fail("The microphone stopped") }
      else if (root.phase === "write") { write.command = [root.tool, "write", root.file, server.port, server.key, root.c.lang]; write.running = true }
    }
  }
  Process {
    id: write
    stdout: StdioCollector { id: said }
    onExited: (code) => { if (root.phase === "write") code === 0 ? root.give(said.text) : root.fail("The model didn't answer. Is the graphics card's memory full?") }
  }
  // One line, whatever was said: in a terminal a new line would run it.
  function give(text) {
    const t = text.replace(/[\s\x00-\x1f\x7f]+/g, " ").trim()
    if (!t) { fail("Nothing was heard"); return }
    last = t
    if (dry) { phase = ""; return }
    if (shown > 0) { away(); calm.start() } else put()
  }
  Timer { id: calm; interval: 350; onTriggered: root.put() }
  function put() {
    if (phase !== "write") return
    if (Sys.locked) { phase = ""; return }
    if (front() !== target) { fail("You went to another window, so nothing was typed"); return }
    // X11 windows don't know the keys wtype makes up. There it is pasted, and the clipboard gets back what it had.
    const w = Hyprland.activeToplevel
    if (w?.lastIpcObject?.xwayland) { typer.calls = [["paste", last + " ", Clips.press(w, false)]]; typer.next(); return }
    typer.calls = Strokes.of(last + " "); typer.next()
  }
  Process {
    id: typer
    property var calls: []
    function next() { command = (calls[0][0] === "paste" ? [root.tool] : ["wtype"]).concat(calls[0]); calls = calls.slice(1); running = true }
    environment: ({ LC_ALL: "C.UTF-8" })
    onExited: (code) => { if (root.phase !== "write") return; if (code !== 0) root.fail("It couldn't be typed"); else if (calls.length) next(); else root.phase = "" }
  }

  // ---- the model ----
  function load() {
    rest.stop()
    if (server.running) return
    server.port = String(20000 + Math.floor(Math.random() * 12000)); server.key = Array.from({ length: 24 }, () => Math.floor(Math.random() * 36).toString(36)).join("")
    server.ended = false; server.command = [tool, "serve", server.port, server.key]; server.running = true
  }
  // Stopped with KILL: Quickshell starts programs with TERM blocked, so this one would stay and keep the memory.
  Process {
    id: server
    property string port
    property string key
    property bool ended: false         // stopped on purpose. Someone may start talking before it is gone
    onExited: {
      if (!root.busy) return
      if (ended && root.phase === "listen") { root.load(); return }
      root.cancel(); root.fail("The model couldn't start. Is the graphics card's memory full?")
    }
  }
  onBusyChanged: if (!busy && server.running) rest.restart()
  Timer { id: rest; interval: Math.max(1, root.c.keep) * 60000; onTriggered: if (!root.busy) { server.ended = true; server.signal(9) } }
  // The graphics driver prepares itself the first time, which takes seconds. Done right after the download, nobody waits for it.
  // It keeps that for each program apart, so it has to go through the server.
  function warm() { if (!programs) return; load(); warmP.command = [tool, "warm", server.port, server.key]; warmP.running = true }
  Process { id: warmP; onExited: if (!root.busy) rest.restart() }
  // What a crash or a restart in the middle of a sentence left behind.
  Component.onCompleted: Sys.sh("rm -rf " + Sys.q(dir))
}
