pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "Schema.js" as Schema

// The settings store. Read with Cfg.o.bar.size, write with Cfg.set("bar.size", 52).
// Saved to ~/.config/akari/settings.json; edits made to that file show up live.
Singleton {
  id: root
  readonly property string home: Quickshell.env("HOME")
  readonly property string conf: Quickshell.env("XDG_CONFIG_HOME") || home + "/.config"
  readonly property string dir: conf + "/akari"
  readonly property var base: Schema.defaults()
  property var o: Schema.defaults()
  property bool ready: false
  property string written: ""
  signal changed(string key)

  function get(key) {
    let v = o
    for (const p of key.split(".")) { if (v === undefined || v === null) return undefined; v = v[p] }
    return v
  }
  function initial(key) {
    let v = base
    for (const p of key.split(".")) v = v ? v[p] : undefined
    return v
  }
  // Whether a row of Schema.js belongs on screen now: `when` names a switch, or a setting and its value ("bar.style=island").
  // "a&b" needs both, "a|b" one of them, and & goes first.
  function meets(when) { return !when || when.split("|").some((any) => any.split("&").every((w) => { const p = w.split("="); return p[0] === "look" ? barLook === p[1] : p.length > 1 ? String(get(p[0])) === p[1] : !!get(p[0]) })) }
  // Shapes the bar no longer has turn into the closest one it does.
  function shape(s) { return ["live", "split", "floating"].includes(s) ? "island" : ["hug", "full"].includes(s) ? "frame" : s }
  function set(key, value) {
    const p = key.split("."), next = Object.assign({}, o)
    let at = next
    for (let i = 0; i < p.length - 1; i++) at = at[p[i]] = Object.assign({}, at[p[i]])
    at[p[p.length - 1]] = value
    o = next
    save.restart()
    changed(key)
  }
  function toggle(key) { set(key, !get(key)) }
  function merge(a, b) {
    for (const k in b) {
      const obj = (v) => v && typeof v === "object" && !Array.isArray(v)
      // Skip values whose type no longer matches, so a bad file can't break the shell.
      if (obj(a[k]) && obj(b[k])) merge(a[k], b[k])
      else if (!(k in a) || (typeof a[k] === typeof b[k] && Array.isArray(a[k]) === Array.isArray(b[k]))) a[k] = b[k]
    }
    return a
  }
  // Switches the bar to a ready-made layout and remembers the one you had.
  function preset(id) { dress(id === "before" ? o.saved : Schema.PRESETS[id][1], id) }
  // `to` is a layout's settings. What a layout changes beyond the usual ones (`extra`: before, after) is put back when the next one comes.
  readonly property var plainBar: ({ "bar.form": {}, "bar.shape": "full", "bar.length": 0, "bar.space": 0, "bar.place": "center" })
  function dress(to, id, apart) {
    const back = id === "before", all = Object.assign({}, back ? { "bar.shape": "full" } : plainBar, to), usual = Object.keys(Schema.PRESETS.frame[1]).concat(Object.keys(plainBar)).filter((k) => !apart?.includes(k))
    const same = (a, b) => JSON.stringify(a) === JSON.stringify(b), was = snap(Object.keys(all)), extra = {}
    delete all.extra; delete all.lent
    for (const k in o.extra) if (same(get(k), o.extra[k][1])) set(k, o.extra[k][0])      // unless you changed it yourself since
    if (!back) for (const k in all) if (!usual.includes(k)) extra[k] = [get(k), all[k]]
    for (const k in all) if (!same(get(k), all[k])) set(k, k === "bar.style" ? shape(all[k]) : all[k])
    set("extra", back ? to.extra ?? {} : extra); set("saved", was); set("look.preset", back ? to["look.preset"] ?? "" : id)
    if (back) set("lent", to.lent ?? {}); else if (!apart && "bar.center" in all) set("lent", {})      // it brought widgets of its own
  }
  // What "go back" needs to put a layout back.
  function snap(more) { const was = { extra: o.extra, lent: o.lent }; for (const k of Object.keys(Schema.PRESETS.frame[1]).concat(Object.keys(plainBar), Object.keys(o.extra), more, "look.preset")) was[k] = get(k); return was }
  // The look the bar has now: a layout, a generated bar ("gen:..."), or the plain frame or island.
  readonly property string barLook: Object.keys(o.bar.form).length ? o.look.preset : o.bar.style === "island" ? o.bar.shape === "tabs" ? "pills" : "island" : o.bar.shape === "full" ? "frame" : o.bar.shape
  readonly property var furniture: ["bar.start", "bar.center", "bar.end", "bar.spaces", "bar.minSpaces", "bar.date"]
  // Only the look of a layout: your widgets and the edge stay. furnish() brings its widgets.
  function wear(id) {
    if (id === barLook && !hollow(id)) return
    const was = snap([])
    if (Schema.BAR_LOOKS.includes(id)) plain(id); else dressUp(id)
    const to = seats(id)
    groups.forEach((k, i) => { if (JSON.stringify(get(k)) !== JSON.stringify(to.row[i])) set(k, to.row[i]) })
    set("lent", to.lent); set("saved", was)
  }
  // Looks of three parts need something in the middle. If you have nothing there, your live island or clock moves in, or a live island
  // comes. `lent` remembers where it was: it goes back there with the next look that can do without, unless you changed the middle.
  readonly property var groups: ["bar.start", "bar.center", "bar.end"]
  function hollow(id) { return ["tabs", "pills", "blades", "beads"].includes(id) && !o.bar.center.length }
  // Which widgets each part has with another look.
  function seats(id) {
    const row = groups.map((k) => get(k).slice()), l = o.lent
    if (l.w && row[1].length === 1 && row[1][0] === l.w && !row[0].includes(l.w) && !row[2].includes(l.w)) { row[1] = []; if (l.from === 0 || l.from === 2) row[l.from].splice(l.at, 0, l.w) }
    if (!["tabs", "pills", "blades", "beads"].includes(id) || row[1].length) return { row: row, lent: {} }
    for (const w of ["island", "clock"]) for (const i of [0, 2]) { const at = row[i].indexOf(w); if (at >= 0) { row[i].splice(at, 1); row[1] = [w]; return { row: row, lent: { w: w, from: i, at: at } } } }
    row[1] = ["island"]
    return { row: row, lent: { w: "island", from: -1, at: 0 } }
  }
  function dressUp(id) {
    const to = Object.assign({}, Schema.PRESETS[id][1])
    for (const k of furniture.concat("bar.edge", "bar.controls")) delete to[k]
    dress(to, id, ["bar.size", "bar.radius"])      // your own thickness and roundness come back with the plain bar
  }
  function furnished(id) { const to = Schema.PRESETS[id]?.[1]; return !to || furniture.every((k) => JSON.stringify(get(k)) === JSON.stringify(to[k])) }
  function furnish(id) { const was = snap([]); for (const k of furniture) set(k, Schema.PRESETS[id][1][k]); set("lent", {}); set("saved", was) }
  // One of BAR_LOOKS: a shape of the frame, or one that floats: the island, or pills. It takes off the form of a layout and what came with it.
  function plain(look) {
    for (const k in o.extra) if (JSON.stringify(get(k)) === JSON.stringify(o.extra[k][1])) set(k, o.extra[k][0])
    set("extra", {})
    if (Object.keys(o.bar.form).length) { for (const k in plainBar) set(k, plainBar[k]); set("look.preset", "") }
    set("bar.style", look === "island" || look === "pills" ? "island" : "frame"); set("bar.shape", look === "pills" ? "tabs" : look === "frame" || look === "island" ? "full" : look)
    if (o.look.preset !== look) set("look.preset", "")
  }
  function load(text) {
    try {
      const mine = JSON.parse(text)
      if (!mine || typeof mine !== "object" || Array.isArray(mine)) throw new Error("settings.json has to be an object")
      const now = merge(Schema.defaults(), mine)
      now.bar.style = shape(now.bar.style)
      now.look.preset = shape(now.look.preset)
      // Until January 2027 these had a form. Now they are shapes of the frame.
      if (["tabs", "notch", "pills"].includes(now.look.preset) && Object.keys(now.bar.form).length) { const pills = now.look.preset === "pills"; now.bar.style = pills ? "island" : "frame"; now.bar.shape = pills ? "tabs" : now.look.preset; now.bar.form = {} }
      if (!["full", "tabs", "ends", "notch"].includes(now.bar.shape)) now.bar.shape = "full"
      // `bar.pills` came in January 2027 with a new look for the bar's widgets. What was still at its old default follows it, once.
      if (mine.bar && mine.bar.pills === undefined) { if (mine.bar.air === 4) now.bar.air = Schema.defaults().bar.air; if (mine.bar.powerColor === "bad") now.bar.powerColor = Schema.defaults().bar.powerColor }
      // Until December 2026 the dashboard was called calendar.
      now.keys = now.keys.map((k) => k.a === "calendar" ? Object.assign({}, k, { a: "dashboard" }) : k)
      // Dolphin gave way to Thunar: move old pins, shortcuts and the folder default over.
      const thunar = (id) => id === "org.kde.dolphin" || id === "org.kde.dolphin.desktop" ? "thunar" : id
      now.dock.pinned = now.dock.pinned.map(thunar).filter((x, i, a) => a.indexOf(x) === i)
      if (now.apps.files === "org.kde.dolphin.desktop") now.apps.files = "thunar.desktop"
      now.keys = now.keys.map((k) => k.a === "custom" && /^dolphin(\s|$)/.test(k.c || "") ? Object.assign({}, k, { c: k.c.replace(/^dolphin/, "thunar") }) : k)
      o = now; changed("")
      return true
    }
    catch (e) { console.warn("settings.json isn't valid JSON, keeping the last good settings:", e); return false }
  }
  function reset() { o = Schema.defaults(); save.restart(); changed("") }
  function path(p) { return p.replace(/^~/, home) }

  Timer { id: save; interval: 350; onTriggered: { root.written = JSON.stringify(root.o, null, 2); file.setText(root.written) } }
  Process {
    running: true
    command: ["mkdir", "-p", root.dir]
    onExited: file.path = root.dir + "/settings.json"
  }
  FileView {
    id: file
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: {
      const t = text()
      if ((t === "" || t !== root.written) && !root.load(t)) {
        // Keep the broken file before anything can save the defaults over it.
        rescue.backup = file.path + ".broken-" + Qt.formatDateTime(new Date(), "yyyyMMdd-HHmmss")
        rescue.running = true
        return
      }
      root.ready = true
    }
    onLoadFailed: { if (path) { root.ready = true; save.restart() } }
  }
  Process {
    id: rescue
    property string backup: ""
    command: ["cp", "--", file.path, backup]
    onExited: (code) => {
      notice.command = ["notify-send", "-a", "Settings", "settings.json isn't valid JSON",
        code === 0 ? "It was copied to " + backup.split("/").pop() + " and the defaults are in use."
          : "Couldn't back it up; check the file before letting the shell save."]
      notice.running = true
      root.ready = true
    }
  }
  Process { id: notice; command: [] }
}
