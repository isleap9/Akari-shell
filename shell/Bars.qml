pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "Schema.js" as Schema
// Bars made by the akari-bar skill, one JSON file each in ~/.config/akari/bars: { name, settings: { "bar.size": 48, ... } }.
Singleton {
  id: root
  readonly property string dir: Cfg.dir + "/bars"
  readonly property string worn: Cfg.o.look.preset.startsWith("gen:") ? Cfg.o.look.preset.slice(4) : ""
  property var all: ({})               // id: { name, settings }
  property string want: ""             // put this one on once the files have been read
  readonly property var needs: ["bar.style", "bar.edge", "bar.size", "bar.radius", "bar.start", "bar.center", "bar.end"]
  readonly property var never: ["bar.cmd", "bar.cmdIcon", "bar.cmdEvery", "bar.cmdClick", "bar.screens"]      // commands and what depends on the PC
  function rows() { const o = {}; for (const g of Schema.PAGES.find((p) => p.id === "bar").groups) for (const r of g.rows) if (!never.includes(r.k)) o[r.k] = r; return o }
  function scan() { find.running = true }
  function wear(id) { want = id; scan() }
  function drop(id) { if (!all[id]) return; Sys.sh("rm -f -- " + Sys.q(dir + "/" + id + ".json")); const o = Object.assign({}, all); delete o[id]; all = o }
  // What is wrong with a bar, one line each. Schema.js says what every setting takes.
  function problems(b) {
    const plain = (x) => !!x && typeof x === "object" && !Array.isArray(x), out = []
    if (!plain(b)) return ["It has to be a JSON object"]
    if (typeof b.name !== "string" || !b.name.trim() || b.name.length > 40 || /[<>&"\\\x00-\x1f]/.test(b.name)) out.push("name has to be 1 to 40 characters, without <, >, &, quotes or backslashes")
    if (!plain(b.settings)) return out.concat(["settings has to be an object"])
    const s = b.settings, known = rows(), used = []
    for (const k of needs) if (!(k in s)) out.push(k + " is missing")
    for (const k in s) {
      const v = s[k], r = known[k], one = (o) => { if (!o.some((x) => x[0] === v)) out.push(k + " has to be one of " + o.map((x) => JSON.stringify(x[0])).join(", ")) }
      if (k === "bar.style") one(Schema.BAR_STYLES)
      else if (k === "bar.edge") one(Schema.EDGES)
      else if (["bar.start", "bar.center", "bar.end"].includes(k)) {
        if (!Array.isArray(v)) { out.push(k + " has to be a list of widgets"); continue }
        for (const w of v) { if (!Schema.MODULES.some((m) => m[0] === w)) out.push(k + " has no widget called " + JSON.stringify(w)); else if (used.includes(w)) out.push("The widget " + w + " is there twice"); used.push(w) }
      }
      else if (!r) out.push(k + " can't be part of a bar")
      else if (r.t === "range") { if (typeof v !== "number" || v < r.min || v > r.max) out.push(k + " has to be " + r.min + " to " + r.max) }
      else if (r.t === "switch") { if (typeof v !== "boolean") out.push(k + " has to be true or false") }
      else if (r.t === "pick" && Array.isArray(r.o)) one(r.o)
      else out.push(k + " can't be part of a bar")
    }
    return out
  }
  function check(text) { try { return problems(JSON.parse(text)) } catch (e) { return ["It isn't valid JSON"] } }
  Process {
    id: find
    running: true
    command: ["sh", "-c", "cd \"$1\" 2>/dev/null || exit 0; for f in *.json; do [ -f \"$f\" ] && printf '\\036%s\\n' \"${f%.json}\" && head -c 8192 -- \"$f\"; done; true", "sh", root.dir]
    stdout: StdioCollector { onStreamFinished: {
      const got = {}
      for (const f of text.split("\x1e").slice(1)) {
        const i = f.indexOf("\n"), id = f.slice(0, i), t = f.slice(i + 1)
        if (/^[a-z0-9][a-z0-9-]{0,39}$/.test(id) && !root.check(t).length) got[id] = JSON.parse(t); else console.warn("Skipped the bar " + id + ", try: akari bar check " + id)
      }
      if (JSON.stringify(got) !== JSON.stringify(root.all)) root.all = got
      const id = root.want
      root.want = ""
      if (id && got[id]) Cfg.dress(got[id].settings, "gen:" + id)
    } }
  }
}
