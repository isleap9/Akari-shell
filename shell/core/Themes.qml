pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "Schema.js" as Schema
// Every ready-made theme: the ones in Schema.js and your own, one JSON file each in ~/.config/akari/themes.
Singleton {
  id: root
  readonly property string dir: Cfg.dir + "/themes"
  readonly property var parts: ["background", "card", "control", "outline", "text", "quiet", "accent", "warning", "danger"]      // the order of Schema.THEMES
  property var mine: ({})
  readonly property var all: Object.assign({}, Schema.THEMES, mine)
  property bool ready: false           // your own have been read
  function scan() { find.running = true }
  // Files may come from strangers and the colours end up in other programs' configs, so only plain hex colours get through.
  function read(id, text) {
    if (!/^[a-z0-9][a-z0-9-]{0,39}$/.test(id) || Schema.THEMES[id] || id === "wallpaper" || id === "accent") return null
    try {
      const t = JSON.parse(text), c = parts.map((p) => t[p])
      if (typeof t.dark !== "boolean" || !c.every((x) => typeof x === "string" && /^#[0-9a-f]{6}$/i.test(x))) return null
      const n = typeof t.name === "string" ? t.name.replace(/[<>&"\\\x00-\x1f]/g, "").trim().slice(0, 40) : ""
      return [n || id, t.dark].concat(c.map((x) => x.toLowerCase()))
    } catch (e) { return null }
  }
  Process {
    id: find
    running: true
    command: ["sh", "-c", "cd \"$1\" 2>/dev/null || exit 0; for f in *.json; do [ -f \"$f\" ] && printf '\\036%s\\n' \"${f%.json}\" && head -c 8192 -- \"$f\"; done; true", "sh", root.dir]
    stdout: StdioCollector { onStreamFinished: {
      const got = {}
      for (const f of text.split("\x1e").slice(1)) { const i = f.indexOf("\n"), id = f.slice(0, i), t = root.read(id, f.slice(i + 1)); if (t) got[id] = t; else console.warn("Skipped the theme " + id + ", try: akari theme check " + id) }
      if (JSON.stringify(got) !== JSON.stringify(root.mine)) root.mine = got
      root.ready = true
    } }
  }
}
