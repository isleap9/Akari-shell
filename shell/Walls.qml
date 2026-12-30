pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
  id: root
  property var files: []
  function scan() { find.running = true }
  function next() {
    if (!files.length) return
    Cfg.set("wall.path", files[(files.indexOf(Cfg.o.wall.path) + 1) % files.length])
  }
  readonly property string dir: Cfg.path(Cfg.o.wall.dir)
  onDirChanged: if (Cfg.ready) scan()
  Connections { target: Cfg; function onReadyChanged() { root.scan() } }
  Process {
    id: find
    command: ["find", "-L", root.dir, "-maxdepth", "3", "-type", "f", "(", "-iname", "*.jpg", "-o", "-iname", "*.jpeg", "-o", "-iname", "*.png", "-o", "-iname", "*.webp", ")"]
    stdout: StdioCollector { onStreamFinished: { root.files = text.split("\n").filter((f) => f).sort(); if (!Cfg.o.wall.path && root.files.length) Cfg.set("wall.path", root.files[0]) } }
  }
  Timer { interval: Cfg.o.wall.every * 60000; repeat: true; running: Cfg.o.wall.show; onTriggered: root.next() }
}
