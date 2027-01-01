pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "Schema.js" as Schema
// Looks you can save, share and load. One JSON file each in ~/.config/akari/looks.
Singleton {
  id: root
  readonly property string dir: Cfg.dir + "/looks"
  property var names: []
  // Only what makes the look. Nothing personal: no paths, commands, shortcuts, notes, screens or places.
  readonly property var keep: ["bar", "island", "look", "theme", "icons", "motion", "fonts", "desk", "dock", "launcher", "win", "notif"]
  readonly property var never: ["bar.cmd", "bar.cmdClick", "desk.photo", "dock.pinned", "launcher.hidden", "launcher.hero", "launcher.heroImage", "launcher.heroHeight", "notif.dnd", "notif.history", "notif.apps", "win.rules"]
  function file(n) { return dir + "/" + clean(n) + ".json" }
  function clean(n) {
    return String(n ?? "").trim()
      .replace(/[\/\\\x00-\x1f\x7f]/g, "").trim()
      .replace(/^\.+/, "").trim()
      .slice(0, 40)
  }
  function pack() { const o = {}; for (const k of keep) o[k] = JSON.parse(JSON.stringify(Cfg.o[k])); for (const k of never) { const p = k.split("."); delete o[p[0]][p[1]] } return o }
  function save(name) { const n = clean(name); if (!n) return; out.path = file(n); out.setText(JSON.stringify(pack(), null, 2)) }
  function use(n) { const id = clean(n); if (!id) return; inn.path = ""; inn.path = file(id) }
  function drop(n) { const id = clean(n); if (!id) return; Sys.sh("rm -f -- " + Sys.q(file(id))); names = names.filter((x) => x !== id) }
  function scan() { find.running = true }
  // Some of these end up in config files of other programs, so odd text is refused.
  function fits(key, v) {
    if (typeof v !== "string") return true
    if (/["'\\`$\n\r{};]/.test(v) || v.length > 60) return false
    for (const p of Schema.PAGES) for (const g of p.groups) for (const r of g.rows) if (r.k === key && r.t === "pick" && typeof r.o !== "string") return r.o.some((x) => x[0] === v)
    return true
  }
  FileView { id: out; printErrors: false; onSaved: root.scan() }
  FileView { id: inn; printErrors: false; onLoaded: {
    try {
      const got = JSON.parse(text())
      if (got.bar && !got.bar.form) got.bar.form = {}      // looks from before there were forms
      if (got.bar && !got.bar.shape) got.bar.shape = "full"      // or shapes of the frame
      // Shared files are only read for known keys with the right type, and never for commands.
      for (const k of root.keep) for (const s in got[k] ?? {}) { const key = k + "." + s, was = Cfg.initial(key); if (was !== undefined && !root.never.includes(key) && typeof was === typeof got[k][s] && Array.isArray(was) === Array.isArray(got[k][s]) && root.fits(key, got[k][s])) Cfg.set(key, key === "bar.style" || key === "look.preset" ? Cfg.shape(got[k][s]) : got[k][s]) }
    } catch (e) { Sys.sh("notify-send -a Settings \"That look can't be read\"") }
  } }
  Process { id: find; running: true; command: ["sh", "-c", "mkdir -p \"$1\"; cd \"$1\"; for f in *.json; do [ -e \"$f\" ] && printf '%s\\n' \"${f%.json}\"; done", "sh", root.dir]; stdout: StdioCollector { onStreamFinished: root.names = text.split("\n").filter((l) => l) } }
}
