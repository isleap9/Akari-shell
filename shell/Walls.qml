pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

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
  Timer { interval: Cfg.o.wall.every * 60000; repeat: true; running: Cfg.o.wall.show; onTriggered: root.next() }
}
