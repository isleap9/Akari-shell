pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "Schema.js" as Schema
// Bars made by the akari-bar skill, one JSON file each in ~/.config/akari/bars: { name, settings: { "bar.size": 48, ... }, form }.
// The form is what makes one look new: up to six pieces that Bar.qml places on the bar and liquid.frag draws. See skills/akari-bar.
Singleton {
  id: root
  readonly property string dir: Cfg.dir + "/bars"
  readonly property string worn: Cfg.o.look.preset.startsWith("gen:") ? Cfg.o.look.preset.slice(4) : ""
  property var all: ({})               // id: { name, settings }
  property string want: ""             // put this one on once the files have been read
  readonly property var needs: ["bar.style", "bar.edge", "bar.size", "bar.radius", "bar.start", "bar.center", "bar.end"]
  readonly property var never: ["bar.cmd", "bar.cmdIcon", "bar.cmdEvery", "bar.cmdClick", "bar.screens"]      // commands and what depends on the PC
  readonly property var fills: ["bg", "low", "card", "high", "ctl", "primaryC", "secondC", "thirdC"]
  readonly property var inks: ["faint", "line", "fg", "accent", "second", "third", "bad", "warn"].concat(fills)
  function paint(role) { return inks.includes(role) ? Theme[role] : Theme.bg }
  // A fill the bar's text can be read on: one that is too close to it gives way to the background.
  function lum(c) { const l = (v) => v <= 0.04045 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4); return 0.2126 * l(c.r) + 0.7152 * l(c.g) + 0.0722 * l(c.b) }
  function fill(role) {
    const own = paint(role), t = lum(Theme.dim)
    for (let i = 0; i < 10; i++) { const c = Theme.mix(own, Theme.bg, i / 10), l = lum(c); if ((Math.max(l, t) + 0.05) / (Math.min(l, t) + 0.05) >= 4.5) return c }
    return Theme.bg
  }
  function plain(x) { return !!x && typeof x === "object" && !Array.isArray(x) }
  // A form with everything filled in, or null when there is none. Looks can bring one too, so it is checked here every time.
  function formOf(f) {
    if (!plain(f) || !Object.keys(f).length || formProblems(f).length) return null
    return Object.assign({ melt: 0 }, f, { pieces: f.pieces.map((p) => Object.assign({ on: "bar", span: [0, 1], grow: [0, 0], cross: [0, 1], edge: false, corner: "round", slant: 0, cut: false, fill: "bg" }, p)) })
  }
  function formProblems(f) {
    if (!plain(f)) return ["form has to be an object"]
    const out = [], num = (v, lo, hi) => typeof v === "number" && isFinite(v) && v >= lo && v <= hi
    const check = (o, where, rules) => { for (const k in o) { const r = rules[k]; if (!r) out.push(where + " has no setting " + k); else if (!r[0](o[k])) out.push(where + "." + k + " has to be " + r[1]) } }
    const between = (lo, hi) => [(v) => num(v, lo, hi), lo + " to " + hi], pair = (lo, hi) => [(v) => Array.isArray(v) && v.length === 2 && v.every((x) => num(x, lo, hi)), "two numbers from " + lo + " to " + hi]
    const one = (l) => [(v) => l.includes(v), "one of " + l.join(", ")], bool = [(v) => typeof v === "boolean", "true or false"]
    check(f, "form", { pieces: [(v) => Array.isArray(v) && v.length > 0 && v.length <= 6 && v.every(plain) && v.some((p) => !p.cut), "a list of 1 to 6 pieces, not all of them cuts"],
      melt: between(0, 40), opacity: between(0, 100), line: [plain, "an object with color and width"], glow: one(inks) })
    if (!("pieces" in f)) out.push("form.pieces is missing")
    else if (Array.isArray(f.pieces)) f.pieces.slice(0, 6).forEach((p, i) => { if (plain(p)) {
      check(p, "form.pieces[" + i + "]", { on: one(["bar", "start", "center", "end", "screen"]), span: pair(0, 1), grow: pair(-400, 400), cross: pair(-0.5, 1.5), edge: bool, radius: between(0, 60), corner: one(["round", "cut", "scoop"]), slant: between(-60, 60), cut: bool, fill: one(fills), fade: one(fills) })
      if (Array.isArray(p.cross) && p.cross[0] >= p.cross[1]) out.push("form.pieces[" + i + "].cross has to go from low to high")
      if (Array.isArray(p.span) && p.span[0] > p.span[1]) out.push("form.pieces[" + i + "].span has to go from low to high")
    } })
    if (plain(f.line)) { check(f.line, "form.line", { color: one(inks), width: between(0, 6) }); if (!("color" in f.line) || !("width" in f.line)) out.push("form.line needs color and width") }
    return out
  }
  function rows() { const o = {}; for (const g of Schema.PAGES.find((p) => p.id === "bar").groups) for (const r of g.rows) if (!never.includes(r.k)) o[r.k] = r; return o }
  function scan() { find.running = true }
  function wear(id) { want = id; scan() }
  function drop(id) { if (!all[id]) return; Sys.sh("rm -f -- " + Sys.q(dir + "/" + id + ".json")); const o = Object.assign({}, all); delete o[id]; all = o }
  // What is wrong with a bar, one line each. Schema.js says what every setting takes.
  function problems(b) {
    const out = []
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
    return "form" in b ? out.concat(formProblems(b.form)) : out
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
      if (id && got[id]) Cfg.dress(Object.assign({}, got[id].settings, { "bar.form": got[id].form ?? {} }), "gen:" + id)
    } }
  }
}
