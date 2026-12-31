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
  readonly property string path: Cfg.o.wall.path
  property string still: ""
  onPathChanged: make()
  function make() { if (!Cfg.ready) return; if (!isVideo(path)) { grab.running = false; still = path; return } grab.running = false; grab.want = frame(path); grab.running = true }
  Process {
    id: grab
    property string want
    command: ["sh", "-c", "[ -s \"$2\" ] || { mkdir -p \"$(dirname \"$2\")\" && ffmpeg -v error -y -ss 1 -i \"$1\" -frames:v 1 -q:v 2 \"$2\"; }", "sh", root.path, want]
    onExited: (code) => { if (code === 0 && root.isVideo(root.path)) root.still = want }      // not when something else was picked meanwhile
  }
  function scan() { find.running = true }
  function next() {
    if (!files.length) return
    Cfg.set("wall.path", files[(files.indexOf(Cfg.o.wall.path) + 1) % files.length])
  }
  readonly property string dir: Cfg.path(Cfg.o.wall.dir)
  onDirChanged: if (Cfg.ready) scan()
  Connections { target: Cfg; function onReadyChanged() { root.scan(); root.make() } }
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
      if (code === 0) { Cfg.set("wall.part", part); if (to !== Cfg.o.wall.path) Cfg.set("wall.path", to) }
      else console.warn("The wallpaper for this part of the day isn't there:", to)
    }
  }
  Connections { target: Cfg; function onChanged(k) { if (k === "wall.byTime" && Cfg.o.wall.byTime && Cfg.o.wall.show) Cfg.set("wall.show", false) } }
}
