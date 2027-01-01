pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Waiting Arch and AUR updates, and those of Akari itself.
Singleton {
  id: root
  property var list: []           // ["name old -> new", ...]
  property var aur: []            // the names among them that come from the AUR
  property string akari: ""       // the line for Akari itself, which is the first in `list`
  property var last: null         // when the last look worked, as a Date
  property bool failed: false     // the last look didn't, so `list` may be old
  property bool busy: proc.running
  readonly property int count: list.length
  function check() { if (Cfg.ready && Cfg.o.updates.on) proc.running = true }
  // Akari goes last, because it starts the shell again. It is left out when it has nothing new, and so are the packages.
  function install() {
    const own = Cfg.o.updates.cmd.trim(), packages = count > (akari ? 1 : 0) || !akari
    const all = "if command -v arch-update >/dev/null; then arch-update; elif command -v yay >/dev/null; then yay -Syu; elif command -v paru >/dev/null; then paru -Syu; else sudo pacman -Syu; fi"
    const steps = []
    if (packages && !own) steps.push(all)
    if (akari) steps.push("bash " + Sys.q(Sys.tool) + " update")
    if (packages && own) Sys.sh(own)
    if (steps.length) Sys.sh(Cfg.o.apps.terminal + " sh -c " + Sys.q(steps.join("; echo; ") + "; echo; printf \"Press Enter to close \"; read x"))
    after.restart()
  }
  Process {
    id: proc
    // checkupdates ends with 2 when there is nothing, and with 1 when it couldn't look, as without a network.
    command: ["sh", "-c", "if command -v checkupdates >/dev/null; then checkupdates; [ $? = 1 ] && echo '#failed'; fi; echo '#aur'; if command -v yay >/dev/null; then yay -Qua; elif command -v paru >/dev/null; then paru -Qua; fi; echo '#akari'; bash \"$1\" update --check 2>/dev/null || echo '#same'", "sh", Sys.tool]
    stdout: StdioCollector {
      onStreamFinished: {
        const all = text.split("\n"), own = all.indexOf("#akari"), lines = own < 0 ? all : all.slice(0, own), at = lines.indexOf("#aur"), real = (l) => l.includes("->")
        root.failed = at < 0 || lines.includes("#failed")
        if (root.failed) return
        root.aur = lines.slice(at).filter(real).map((l) => l.trim().split(/\s+/)[0])
        // "#same" means GitHub didn't answer: what was known stays.
        if (own >= 0 && !all.includes("#same")) root.akari = all.slice(own).find(real) ?? ""
        root.list = (root.akari ? [root.akari] : []).concat(lines.filter(real))
        root.last = new Date()
      }
    }
  }
  Timer { interval: 25000; running: Cfg.ready; onTriggered: root.check() }
  Timer { id: after; interval: 240000; onTriggered: root.check() }
  Timer { interval: Cfg.o.updates.every * 3600000; repeat: true; running: Cfg.o.updates.on; onTriggered: root.check() }
}
