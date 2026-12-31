pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Screen brightness: laptop panels through brightnessctl, external monitors through ddcutil.
Singleton {
  id: root
  property var screens: []        // [{ id, name, v }] with v from 0 to 1; id is an i2c bus, or "panel"
  property bool looked: false
  property bool again: false
  signal shown(real v)
  function look(force) {
    if (looked && !force) return
    looked = true
    if (find.running) { again = true; return }
    find.running = true
  }
  Timer { id: rerun; interval: 100; onTriggered: if (!find.running) find.running = true }
  Connections { target: Quickshell; function onScreensChanged() { root.look(true) } }
  Connections { target: Cfg; function onChanged(k) { if (k === "displays.ddc" || k === "") root.look(true) } }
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
p=$(brightnessctl -m -c backlight 2>/dev/null | head -1 | awk -F, 'NF{sub("%","",$4); print $4}')
if [ -n "$p" ]; then
  n=""
  for s in /sys/class/drm/card*-*/status; do
    [ -e "$s" ] || continue
    c=$(basename "$(dirname "$s")")
    c=$(printf '%s' "$c" | sed 's/^card[0-9]*-//')
    case "$c" in
      eDP*|LVDS*|DSI*) [ "$(cat "$s" 2>/dev/null)" = connected ] && { n=$c; break; } ;;
    esac
  done
  [ -n "$n" ] || n=Built-in
  echo "panel|$n|$p"
fi
` + (Cfg.o.displays.ddc ? `command -v ddcutil >/dev/null && ddcutil detect --brief 2>/dev/null | awk '/^Display/{on=1} /^Invalid/{on=0} on&&/I2C bus/{sub(".*i2c-",""); b=$0} on&&/DRM.connector/{sub(".*card[0-9]+-",""); print b "|" $0}' | while IFS='|' read b n; do v=$(ddcutil --bus $b getvcp 10 --brief 2>/dev/null | awk '{print $4*100/$5}'); [ -n "$v" ] && echo "$b|$n|$v"; done` : "") + "; true"]
    stdout: StdioCollector { onStreamFinished: { root.screens = text.split("\n").filter((l) => l).map((l) => { const f = l.split("|"); return { id: f[0], name: f[1], v: f[2] / 100 } }); if (root.pending) { root.go(...root.pending); root.pending = null } } }
    onExited: if (root.again) { root.again = false; rerun.restart() }
  }
}
