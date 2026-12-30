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
  function load(text) {
    try { o = merge(Schema.defaults(), JSON.parse(text)); changed("") }
    catch (e) { console.warn("settings.json isn't valid JSON, keeping the last good settings:", e) }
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
      if (t && t !== root.written) root.load(t)
      root.ready = true
    }
    onLoadFailed: { if (path) { root.ready = true; save.restart() } }
  }
}
