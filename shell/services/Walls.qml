pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

Singleton {
  id: root
  property var files: []
  // Colours, the lock screen and the login screen need a picture, so videos lend them one frame.
  function isVideo(p) { return /\.(mp4|webm|mkv|mov)$/i.test(p) }
  function frame(p) { return (Quickshell.env("XDG_CACHE_HOME") || Cfg.home + "/.cache") + "/akari/stills/" + Qt.md5(p) + ".jpg" }
  function thumb(p) { return frame(p).replace(/\.jpg$/, ".thumb.jpg") }
  // One picture for every screen (`wall.path`), and on top of that the ones screens have to themselves (`wall.each`).
  // `path` and `still` are the main screen's: the colours, the lock screen and the login screen follow that one.
  readonly property bool many: Quickshell.screens.length > 1
  function of(name) { const p = Cfg.o.wall.each[name]; return typeof p === "string" && p ? p : Cfg.o.wall.path }
  readonly property string path: of(Sys.mainScreen)
  readonly property bool split: Quickshell.screens.some((s) => of(s.name) !== path)
  // Puts a picture on one screen, or on all of them without a name.
  function put(p, name) {
    if (!p) return
    if (!name && many) { wear({ path: p, each: {} }); return }
    const main = Sys.mainScreen, each = Object.assign({}, Cfg.o.wall.each)
    if (name && name !== main) { each[name] = p; wear({ path: Cfg.o.wall.path, each: each }); return }
    // The main screen has the common one, so the others keep what they show now.
    for (const s of Quickshell.screens) if (s.name !== main) each[s.name] = of(s.name)
    delete each[main]
    wear({ path: p, each: each })
  }
  function worn() { return { path: Cfg.o.wall.path, each: Cfg.o.wall.each } }
  // Both at once, or a screen that gives up its own picture would flash the old common one.
  function wear(to) {
    const each = {}
    for (const k in to.each) if (to.each[k] !== to.path) each[k] = to.each[k]
    if (to.path === Cfg.o.wall.path && JSON.stringify(each) === JSON.stringify(Cfg.o.wall.each)) return
    Cfg.set("wall", Object.assign({}, Cfg.o.wall, { path: to.path, each: each }))
  }
  property var frames: ({})              // video: its frame, once there is one
  function stillOf(p) { return isVideo(p) ? frames[p] ?? "" : p }
  property string still: ""
  readonly property string ahead: Cfg.ready ? stillOf(path) : ""      // empty while a video's frame is being made: the old one stays
  onAheadChanged: if (ahead) still = ahead
  Variants {
    model: Cfg.ready ? Quickshell.screens.map((s) => root.of(s.name)).filter((p, i, a) => root.isVideo(p) && a.indexOf(p) === i) : []
    Process {
      required property string modelData
      running: true
      command: ["sh", "-c", "[ -s \"$2\" ] || { mkdir -p \"$(dirname \"$2\")\" && ffmpeg -v error -y -ss 1 -i \"$1\" -frames:v 1 -q:v 2 \"$2\"; }", "sh", modelData, root.frame(modelData)]
      onExited: (code) => { if (code === 0) root.frames = Object.assign({}, root.frames, { [modelData]: root.frame(modelData) }) }
    }
  }
  function scan() { find.running = true }
  function next() {
    if (!files.length) return
    const after = (p) => files[(files.indexOf(p) + 1) % files.length]
    if (!split) { put(after(path)); return }
    const main = Sys.mainScreen, each = Object.assign({}, Cfg.o.wall.each)      // each screen goes on from its own
    for (const s of Quickshell.screens) if (s.name !== main) each[s.name] = after(of(s.name))
    delete each[main]
    wear({ path: after(path), each: each })
  }
  readonly property string dir: Cfg.path(Cfg.o.wall.dir)
  onDirChanged: if (Cfg.ready) scan()
  Connections { target: Cfg; function onReadyChanged() { root.scan() } }
  Process {
    id: find
    command: ["find", "-L", root.dir, "-maxdepth", "3", "-type", "f", "(", "-iname", "*.jpg", "-o", "-iname", "*.jpeg", "-o", "-iname", "*.png", "-o", "-iname", "*.webp", "-o", "-iname", "*.mp4", "-o", "-iname", "*.webm", "-o", "-iname", "*.mkv", "-o", "-iname", "*.mov", ")"]
    stdout: StdioCollector { onStreamFinished: { root.files = text.split("\n").filter((f) => f).sort(); if (!Cfg.o.wall.path && root.files.length) Cfg.set("wall.path", root.files[0]) } }
  }
  Timer { interval: Cfg.o.wall.every * 60000; repeat: true; running: Cfg.o.wall.show && !Cfg.o.wall.byTime; onTriggered: root.next() }

  // A picture for each part of the day. `wall.part` remembers which one was put on last, so one picked by hand stays until the next part.
  SystemClock { id: clock; precision: SystemClock.Minutes; enabled: Cfg.o.wall.byTime }
  readonly property string part: {
    if (!Cfg.ready || !Cfg.o.wall.byTime) return ""
    const h = clock.hours, p = h < 6 || h >= 22 ? "night" : h < 10 ? "morning" : h < 18 ? "day" : "evening"
    const began = new Date(clock.date.getTime() - 6 * 3600000)      // the night belongs to the day before
    return Qt.formatDate(began, "yyyy-MM-dd") + " " + p + " " + Cfg.path(Cfg.o.wall[p].replace(/^file:\/\//, ""))
  }
  onPartChanged: if (part && part !== Cfg.o.wall.part) Qt.callLater(turn)
  function turn() {
    if (!part || part === Cfg.o.wall.part) return
    const to = part.split(" ").slice(2).join(" ")
    if (!to) { Cfg.set("wall.part", part); return }
    look.running = false; look.part = part; look.to = to; look.running = true
  }
  Process {
    id: look
    property string part
    property string to
    command: ["test", "-f", to]
    onExited: (code) => {
      if (part !== root.part) return
      if (code === 0) { Cfg.set("wall.part", part); root.put(to) }
      else console.warn("The wallpaper for this part of the day isn't there:", to)
    }
  }
  Connections { target: Cfg; function onChanged(k) { if (k === "wall.byTime" && Cfg.o.wall.byTime && Cfg.o.wall.show) Cfg.set("wall.show", false) } }
}
