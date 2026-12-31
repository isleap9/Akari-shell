import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam
import qs.core

// The shell's own lock screen. The login screen (sddm/Main.qml) looks the same: change it with LockFace.qml. The compositor keeps the session covered even if the shell stops.
// If this file can't load (Quickshell built without PAM), Sys.lock() uses hyprlock instead.
Scope {
  id: root
  property string typed: ""
  property string note: ""
  property bool wrong: false
  property string confirm: ""       // restart or poweroff waiting for a second click
  Timer { id: disarm; interval: 3000; onTriggered: root.confirm = "" }
  function arm() { disarm.restart() }
  property int letters: 0           // how long the right password was, for the unlock animation
  readonly property bool busy: pam.active
  property string who: Quickshell.env("USER") ?? ""      // or your real name, if the account has one
  Process { running: true; command: ["sh", "-c", "getent passwd \"$(id -u)\" | cut -d: -f5 | cut -d, -f1"]; stdout: StdioCollector { onStreamFinished: if (text.trim()) root.who = text.trim() } }
  Component.onCompleted: Sys.canLock = true
  Component.onDestruction: Sys.canLock = false
  function submit() { if (pam.active || !typed) return; note = ""; wrong = false; if (!pam.start()) { note = "Couldn't check the password"; wrong = true } }
  Connections { target: Sys; function onLockedChanged() { root.typed = ""; root.note = ""; root.wrong = false; root.confirm = "" } }
  PamContext {
    id: pam
    config: Cfg.o.lock.pam
    onPamMessage: { if (responseRequired) { respond(root.typed) } else if (message) root.note = message }
    onCompleted: (result) => {
      if (result === PamResult.Success) root.letters = root.typed.length
      root.typed = ""
      if (result === PamResult.Success) { root.note = ""; Sys.locked = false }
      else { root.wrong = true; root.note = result === PamResult.MaxTries ? "Too many tries. Wait a little" : "That didn't work. Try again" }
    }
  }
  WlSessionLock {
    id: session
    locked: Sys.locked
    WlSessionLockSurface {
      id: win
      color: Theme.bg
      LockFace { lock: root }
    }
  }

  // The unlock animation never holds up unlocking: the session is already open while a picture of the lock screen fades on top of it.
  // The picture is made once the screen is locked, lets every click through and goes away by the clock, whatever happens.
  property bool ghosts: false
  property bool leaving: false
  readonly property int long: Math.min(600, Theme.ms(560))
  Connections { target: Sys; function onLockedChanged() {
      if (Sys.locked) { done.stop(); root.ghosts = false; root.leaving = false; root.letters = 0 }
      else if (root.ghosts) { root.leaving = true; done.restart() }
    } }
  // Quickshell doesn't say when `secure` becomes true, so look.
  Timer { interval: 300; repeat: true; running: Sys.locked && !root.ghosts && Cfg.o.motion.speed > 0; onTriggered: if (session.secure) root.ghosts = true }
  Timer { id: done; interval: root.long + 80; onTriggered: { root.ghosts = false; root.leaving = false } }
  Variants {
    model: root.ghosts ? Quickshell.screens : []
    PanelWindow {
      id: veil
      required property var modelData
      screen: modelData
      WlrLayershell.namespace: "akari-unlock"
      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      exclusionMode: ExclusionMode.Ignore
      anchors { top: true; bottom: true; left: true; right: true }
      color: "transparent"
      mask: Region {}
      LockFace {
        lock: root; ghost: true
        readonly property bool go: root.leaving
        onGoChanged: if (go) leave.start()
        goal: { const b = Cfg.o.bar, e = b.edge, far = b.size / 2 + 4; return Qt.point(e === "left" ? far : e === "right" ? veil.width - far : veil.width / 2, e === "top" ? far : e === "bottom" ? veil.height - far : veil.height / 2) }
        NumberAnimation on out { id: leave; running: false; from: 0.001; to: 1; duration: root.long }
      }
    }
  }
}
