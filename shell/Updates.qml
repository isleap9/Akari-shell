pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Waiting Arch and AUR updates.
Singleton {
  id: root
  property var list: []           // ["name old -> new", ...]
  property bool busy: proc.running
  readonly property int count: list.length
  function check() { if (Cfg.ready && Cfg.o.updates.on) proc.running = true }
  function install() {
    Sys.sh(Cfg.o.updates.cmd.trim() || Cfg.o.apps.terminal + " sh -c 'if command -v arch-update >/dev/null; then arch-update; elif command -v yay >/dev/null; then yay -Syu; elif command -v paru >/dev/null; then paru -Syu; else sudo pacman -Syu; fi; echo; printf \"Press Enter to close \"; read x'")
    after.restart()
  }
  Process {
    id: proc
    command: ["sh", "-c", "command -v checkupdates >/dev/null && checkupdates; if command -v yay >/dev/null; then yay -Qua; elif command -v paru >/dev/null; then paru -Qua; fi; true"]
    stdout: StdioCollector { onStreamFinished: root.list = text.split("\n").filter((l) => l.includes("->")) }
  }
  Timer { interval: 25000; running: Cfg.ready; onTriggered: root.check() }
  Timer { id: after; interval: 240000; onTriggered: root.check() }
  Timer { interval: Cfg.o.updates.every * 3600000; repeat: true; running: Cfg.o.updates.on; onTriggered: root.check() }
}
