pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Screen recording with gpu-screen-recorder, which encodes on the graphics card.
Singleton {
  id: root
  readonly property var c: Cfg.o.record
  property bool on: false          // recording, so not while you are still choosing an area
  property int secs: 0
  property string file: ""
  readonly property string time: Math.floor(secs / 60) + ":" + String(secs % 60).padStart(2, "0")
  function start(area, screen) {
    if (proc.running) return
    file = Cfg.path(c.dir) + "/" + Qt.formatDateTime(new Date(), "yyyy-MM-dd_HH-mm-ss") + ".mp4"
    proc.command = ["sh", "-c", "command -v gpu-screen-recorder >/dev/null || { notify-send -a Recorder \"Get 'Recording and text from the screen' in Akari Hello to record\"; exit 127; }; mkdir -p " + Sys.q(Cfg.path(c.dir)) + "; sleep 0.6; "
      + (area ? "area=$(slurp -f '%wx%h+%x+%y') || exit 1; " : "") + "echo started; exec gpu-screen-recorder -w " + (area ? "region -region \"$area\"" : Sys.q(screen || "screen")) + " -f " + c.fps
      + (c.sound === "none" ? "" : " -a " + (c.sound === "both" ? "'default_output|default_input'" : "default_output")) + " -o " + Sys.q(file)]
    secs = 0; proc.running = true
  }
  function stop() { if (on) proc.signal(2) }        // SIGINT saves the file
  function toggle(area, screen) { on ? stop() : start(area, screen) }
  Timer { interval: 1000; repeat: true; running: root.on; onTriggered: root.secs++ }
  Process {
    id: proc
    stdout: SplitParser { onRead: (l) => { if (l === "started") root.on = true } }
    onExited: { const was = root.on; root.on = false; if (was) Sys.sh("f=" + Sys.q(root.file) + "; [ -s \"$f\" ] || { notify-send -a Recorder 'Nothing was recorded'; exit; }; [ \"$(notify-send -a Recorder -A open='Show file' 'Recording saved' \"$(basename \"$f\")\")\" = open ] && xdg-open \"$(dirname \"$f\")\"") }
  }
}
