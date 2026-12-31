pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Screen brightness: laptop panels through brightnessctl, external monitors through ddcutil.
Singleton {
  id: root
  property var screens: []        // [{ id, name, v }] with v from 0 to 1; id is an i2c bus, or "panel"
  property bool looked: false
  signal shown(real v)
  function look() { if (looked) return; looked = true; find.running = true }
  function set(id, v) {
    v = Math.max(0.01, Math.min(1, v))
    screens = screens.map((s) => s.id === id ? Object.assign({}, s, { v: v }) : s)
    todo[id] = v; push.restart()
  }
  function step(d, name) {
    looked ? go(d, name) : (pending = [d, name], look())
  }
  property var pending: null
  function go(d, name) { const s = screens.find((x) => x.name === name) ?? screens[0]; if (s) { set(s.id, s.v + d); shown(Math.max(0.01, Math.min(1, s.v + d))) } }
  readonly property var todo: ({})
  Timer { id: push; interval: 180; onTriggered: { for (const id in root.todo) { const p = Math.round(root.todo[id] * 100); Sys.sh(id === "panel" ? "brightnessctl -q set " + p + "%" : "ddcutil --bus " + id + " --noverify setvcp 10 " + p); delete root.todo[id] } } }
  Process {
    id: find
    command: ["sh", "-c", `
brightnessctl -m -c backlight 2>/dev/null | head -1 | awk -F, 'NF{sub("%","",$4); print "panel|Built-in|" $4}'
` + (Cfg.o.displays.ddc ? `command -v ddcutil >/dev/null && ddcutil detect --brief 2>/dev/null | awk '/^Display/{on=1} /^Invalid/{on=0} on&&/I2C bus/{sub(".*i2c-",""); b=$0} on&&/DRM.connector/{sub(".*card[0-9]+-",""); print b "|" $0}' | while IFS='|' read b n; do v=$(ddcutil --bus $b getvcp 10 --brief 2>/dev/null | awk '{print $4*100/$5}'); [ -n "$v" ] && echo "$b|$n|$v"; done` : "") + "; true"]
    stdout: StdioCollector { onStreamFinished: { root.screens = text.split("\n").filter((l) => l).map((l) => { const f = l.split("|"); return { id: f[0], name: f[1], v: f[2] / 100 } }); if (root.pending) { root.go(...root.pending); root.pending = null } } }
  }
}
