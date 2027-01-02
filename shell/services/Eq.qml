pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
// A ten-band equaliser. EasyEffects does the work; this writes a preset called "akari" and loads it.
// EasyEffects has no equaliser of its own: without the LSP plugins it runs, and changes nothing.
Singleton {
  id: root
  readonly property var hz: [32, 64, 125, 250, 500, 1000, 2000, 4000, 8000, 16000]
  readonly property var sets: [["Flat", [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]], ["Bass", [6, 5, 4, 2, 0, 0, 0, 0, 0, 0]], ["Voice", [-3, -2, -1, 1, 3, 4, 3, 1, 0, -1]], ["Treble", [0, 0, 0, 0, 0, 1, 2, 4, 5, 6]], ["Footsteps", [-6, -5, -3, 0, 1, 2, 4, 5, 3, 0]]]
  readonly property var bands: Cfg.o.eq.bands
  property bool ready: true            // both are installed
  property bool known: false
  // After logging in nothing else starts EasyEffects.
  function wake() { if (known && ready && Cfg.ready && Cfg.o.eq.on) push(true) }
  Connections { target: Cfg; function onReadyChanged() { root.wake() } }
  function look() { if (!tools.running) tools.running = true }
  Process {
    id: tools
    running: true
    command: ["sh", "-c", "command -v easyeffects >/dev/null && ls -d /usr/lib/lv2/lsp-plugins*.lv2 >/dev/null 2>&1"]
    onExited: (code) => { const had = root.ready; root.ready = code === 0; root.known = true; if (had) root.wake(); else if (root.ready && Cfg.o.eq.on) root.push(false, true) }
  }
  function band(i, v) { Cfg.set("eq.bands", bands.map((x, k) => k === i ? Math.round(v) : x)) }
  // idle: only when EasyEffects isn't running yet, such as after logging in. afresh: it only looks for plugins when it starts.
  function push(idle, afresh) {
    const side = {}
    hz.forEach((f, i) => side["band" + i] = { frequency: f, gain: bands[i], mode: "APO (DR)", mute: false, q: 1.5, slope: "x1", solo: false, type: "Bell", width: 4 })
    const top = Math.max(0, ...bands)      // leave room, or boosted bands distort
    const o = { output: { blocklist: [], "equalizer#0": { balance: 0, bypass: !Cfg.o.eq.on, "input-gain": -top, "output-gain": 0, mode: "IIR", "num-bands": 10, "pitch-left": 0, "pitch-right": 0, "split-channels": false, left: side, right: side }, plugins_order: ["equalizer#0"] } }
    // Version 8 reads ~/.local/share, version 7 ~/.config. Only the right one: version 8 moves what it finds in the other to the trash.
    Sys.sh((idle ? "pgrep -x easyeffects >/dev/null && exit; " : "") + (afresh ? "easyeffects -q >/dev/null 2>&1; for i in 1 2 3 4 5 6 7 8 9 10; do pgrep -x easyeffects >/dev/null || break; sleep 0.3; done; " : "")
      + "case $(easyeffects --version 2>/dev/null | grep -oE '[0-9]+' | head -n 1) in [1-7]) d=${XDG_CONFIG_HOME:-$HOME/.config};; *) d=${XDG_DATA_HOME:-$HOME/.local/share};; esac; d=$d/easyeffects/output; "
      + "mkdir -p \"$d\" && printf %s " + Sys.q(JSON.stringify(o)) + " > \"$d/akari.json\"; "
      + "pgrep -x easyeffects >/dev/null || { easyeffects --gapplication-service >/dev/null 2>&1 & sleep 2; }; easyeffects -l akari")
  }
  // Also when the settings are reset, or changed in the file.
  readonly property string want: Cfg.o.eq.on ? JSON.stringify(bands) : ""
  onWantChanged: if (Cfg.ready) late.restart()
  Timer { id: late; interval: 500; onTriggered: if (root.ready) root.push(false) }
}
