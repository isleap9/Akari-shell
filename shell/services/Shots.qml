pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.core

// Screenshots, whoever asks for one. hyprshot takes, saves and copies them. The last one is shown for a while (`file`): by the
// bar on that screen as a drawer (FrameShot.qml), or by ShotCard.qml where no bar can.
Singleton {
  id: root
  readonly property var c: Cfg.o.shot
  readonly property string dir: Cfg.home + "/Pictures/Screenshots"
  readonly property var modes: ({ area: "region", window: "window", screen: "output" })
  property string file: ""         // the one on show
  property string next: ""         // and the one that is still being read
  property string on: ""           // the screen it was taken on
  property bool lifting: false     // it is being dragged into another app
  readonly property string url: address(file)
  function address(path) { return path ? "file://" + path.split("/").map(encodeURIComponent).join("/") : "" }

  // `wait` gives a menu the time to close, in seconds.
  function take(what, wait) {
    const mode = modes[what]
    if (!mode || Sys.locked) return
    hide()      // or it would be in the picture
    // hyprshot hands the saved file to the command after --, so echo tells us where it is. It quits before that is
    // done, so head does the waiting: for that line, or for nothing when the choice was cancelled. Without the preview it says so itself.
    const cmd = "sleep " + (wait ?? 0) + "; hyprshot -m " + mode + " --output-folder " + Sys.q(dir)
    if (c.on) shooter.createObject(root, { command: ["sh", "-c", cmd + " --silent -- echo | head -n 1"] }); else Sys.sh(cmd)
  }
  function show(path) { file = ""; on = Hyprland.focusedMonitor?.name ?? ""; next = path }
  function hide() { if (!lifting) file = next = "" }
  // Read before it is shown, so the drawer knows its size from the start.
  readonly property size small: Qt.size(560, 360)
  Image { id: early; source: root.address(root.next); sourceSize: root.small; asynchronous: true; cache: false; onStatusChanged: if (status === Image.Ready && root.next) { const f = root.next; root.size = Qt.size(implicitWidth, implicitHeight); root.file = f; root.next = "" } }
  property size size: small
  function copy() { Sys.sh("wl-copy --type image/png < " + Sys.q(file)) }
  // The ones open in the editor (shot/Editor.qml), a window each.
  property var drafts: []
  function edit() { if (file && !drafts.includes(file)) drafts = drafts.concat([file]); hide() }
  function closed(path) { drafts = drafts.filter((f) => f !== path) }
  function folder() { Sys.sh("xdg-open " + Sys.q(dir)); hide() }
  // Into the bin, so a slip can be undone.
  function remove() { Sys.sh("gio trash " + Sys.q(file) + " || notify-send -a Capture \"Couldn't delete the screenshot\""); hide() }

  Component {
    id: shooter
    Process {
      running: true
      stdout: SplitParser { onRead: (l) => { if (l.startsWith("/")) root.show(l) } }
      onExited: destroy()
    }
  }
  readonly property var screen: Quickshell.screens.find((s) => s.name === on) ?? Quickshell.screens.find((s) => s.name === Sys.mainScreen) ?? null
  // Whether that screen has a bar to show it. Over a fullscreen window there is none.
  readonly property bool inBar: !!screen && Sys.shows(Cfg.o.bar.screens, screen) && !(Hyprland.monitorFor(screen)?.activeWorkspace?.hasFullscreen ?? false)

  property int seen: 0             // how many FrameShots there are: with a panel in its place there is none, and the clock waits
  property var holder: null        // the one the pointer is on
  Timer { running: root.file !== "" && root.seen > 0 && !root.holder && !root.lifting; interval: root.c.time * 1000; onTriggered: root.hide() }
  Connections { target: Sys; function onLockedChanged() { if (Sys.locked) root.hide() } }
}
