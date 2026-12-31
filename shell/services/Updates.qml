pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Waiting Arch and AUR updates.
Singleton {
  id: root
  property var list: []           // ["name old -> new", ...]
  property var aur: []            // the names among them that come from the AUR
  property var last: null         // when the last look worked, as a Date
  property bool failed: false     // the last look didn't, so `list` may be old
  property bool busy: proc.running
  readonly property int count: list.length
  function check() { if (Cfg.ready && Cfg.o.updates.on) proc.running = true }
  function install() {
    Sys.sh(Cfg.o.updates.cmd.trim() || Cfg.o.apps.terminal + " sh -c 'if command -v arch-update >/dev/null; then arch-update; elif command -v yay >/dev/null; then yay -Syu; elif command -v paru >/dev/null; then paru -Syu; else sudo pacman -Syu; fi; echo; printf \"Press Enter to close \"; read x'")
    after.restart()
  }
  Process {
    id: proc
    // checkupdates ends with 2 when there is nothing, and with 1 when it couldn't look, as without a network.
    command: ["sh", "-c", "if command -v checkupdates >/dev/null; then checkupdates; [ $? = 1 ] && echo '#failed'; fi; echo '#aur'; if command -v yay >/dev/null; then yay -Qua; elif command -v paru >/dev/null; then paru -Qua; fi; true"]
    stdout: StdioCollector {
      onStreamFinished: {
        const lines = text.split("\n"), at = lines.indexOf("#aur"), real = (l) => l.includes("->")
        root.failed = at < 0 || lines.includes("#failed")
        if (root.failed) return
        root.aur = lines.slice(at).filter(real).map((l) => l.trim().split(/\s+/)[0])
        root.list = lines.filter(real)
        root.last = new Date()
      }
    }
  }
  Timer { interval: 25000; running: Cfg.ready; onTriggered: root.check() }
  Timer { id: after; interval: 240000; onTriggered: root.check() }
  Timer { interval: Cfg.o.updates.every * 3600000; repeat: true; running: Cfg.o.updates.on; onTriggered: root.check() }
}
