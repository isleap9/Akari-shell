pragma Singleton
import QtQuick
import Quickshell
import qs.core
// A ten-band equaliser. EasyEffects does the work; this writes a preset called "akari" and loads it.
Singleton {
  id: root
  readonly property var hz: [32, 64, 125, 250, 500, 1000, 2000, 4000, 8000, 16000]
  readonly property var sets: [["Flat", [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]], ["Bass", [6, 5, 4, 2, 0, 0, 0, 0, 0, 0]], ["Voice", [-3, -2, -1, 1, 3, 4, 3, 1, 0, -1]], ["Treble", [0, 0, 0, 0, 0, 1, 2, 4, 5, 6]], ["Footsteps", [-6, -5, -3, 0, 1, 2, 4, 5, 3, 0]]]
  readonly property var bands: Cfg.o.eq.bands
  function band(i, v) { Cfg.set("eq.bands", bands.map((x, k) => k === i ? Math.round(v) : x)) }
  function push() {
    const side = {}
    hz.forEach((f, i) => side["band" + i] = { frequency: f, gain: bands[i], mode: "APO (DR)", mute: false, q: 1.5, slope: "x1", solo: false, type: "Bell", width: 4 })
    const top = Math.max(0, ...bands)      // leave room, or boosted bands distort
    const o = { output: { blocklist: [], "equalizer#0": { balance: 0, bypass: !Cfg.o.eq.on, "input-gain": -top, "output-gain": 0, mode: "IIR", "num-bands": 10, "pitch-left": 0, "pitch-right": 0, "split-channels": false, left: side, right: side }, plugins_order: ["equalizer#0"] } }
    // Version 8 reads ~/.local/share, version 7 ~/.config.
    Sys.sh("command -v easyeffects >/dev/null || { notify-send -a Sound 'Get easyeffects in Akari Hello to use the equaliser'; exit; }; for d in \"${XDG_DATA_HOME:-$HOME/.local/share}\" \"${XDG_CONFIG_HOME:-$HOME/.config}\"; do mkdir -p \"$d/easyeffects/output\" && printf %s " + Sys.q(JSON.stringify(o)) + " > \"$d/easyeffects/output/akari.json\"; done; pgrep -x easyeffects >/dev/null || { easyeffects --gapplication-service >/dev/null 2>&1 & sleep 2; }; easyeffects -l akari")
  }
  Connections { target: Cfg; function onChanged(k) { if (k === "eq.on" || (k === "eq.bands" && Cfg.o.eq.on)) late.restart() } }
  Timer { id: late; interval: 500; onTriggered: root.push() }
}
