pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.core

// Favourites of the clipboard. cliphist forgets old things, so each favourite is a copy of its own:
// a file named after its checksum in the state folder, which only you can read, and a line in index.json.
Singleton {
  id: root
  readonly property string dir: Sys.stateDir + "/clips"
  property var all: []             // { f: file, id: cliphist's number, line: how cliphist lists it, pic, text }
  property bool loaded: false
  FileView {
    id: index
    path: root.dir + "/index.json"; printErrors: false
    onLoaded: { try { const a = JSON.parse(text()); if (Array.isArray(a)) root.all = a.filter((x) => x && /^[0-9a-f]{64}$/.test(x.f) && typeof x.line === "string") } catch (e) { console.warn("Clipboard favourites:", e) } root.loaded = true }
    onLoadFailed: root.loaded = true
  }
  function save(list) { all = list; index.setText(JSON.stringify(list)) }
  // Two pictures, or two long texts, can look the same in cliphist's list. Those only match by number.
  function find(id, line, pic) { return all.find((x) => x.line === line && (x.id === id || (!pic && !line.endsWith("…")))) ?? null }
  function add(id, line, pic) {
    if (!loaded || copy.running) return
    copy.item = { id: id, line: line, pic: pic }
    copy.command = ["sh", "-c", "umask 077; mkdir -p \"$1\" && cd \"$1\" && t=$(mktemp) || exit 1; cliphist decode \"$2\" > \"$t\" && [ -s \"$t\" ] || { rm -f \"$t\"; exit 1; }; h=$(sha256sum < \"$t\" | cut -c1-64); mv \"$t\" \"$h\" && echo \"$h\" && [ -z \"$3\" ] && head -c 4000 \"$h\"; exit 0", "sh", dir, id, pic ? "pic" : ""]
    copy.running = true
  }
  Process {
    id: copy
    property var item: null
    stdout: StdioCollector {
      onStreamFinished: {
        const i = text.indexOf("\n"), f = text.slice(0, i)
        if (!/^[0-9a-f]{64}$/.test(f)) { console.warn("Couldn't keep that as a favourite"); return }
        root.save([Object.assign({ f: f, text: text.slice(i + 1) }, copy.item)].concat(root.all.filter((x) => x.f !== f)))
      }
    }
  }
  // It goes back to the top of the history, so a wrong click loses nothing.
  function remove(x) {
    save(all.filter((y) => y.f !== x.f))
    Sys.sh("cliphist store < " + Sys.q(dir + "/" + x.f) + " && rm -f " + Sys.q(dir + "/" + x.f))
  }
  function use(x, paste) { give("wl-copy " + (x.pic ? "" : "--type text/plain ") + "< " + Sys.q(dir + "/" + x.f), x.pic, paste) }
  // Runs a command that copies something, then presses paste in the window you were in. Terminals want Shift for text, but not
  // for a picture, which only programs in them can read. Without a window there it is only copied.
  function give(copy, pic, paste) {
    const w = paste ? Hyprland.activeToplevel : null, here = w && (w.workspace === Hyprland.focusedWorkspace || w.workspace?.name.startsWith("special"))
    Sys.sh(copy + (here ? " && sleep 0.15 && " + press(w, pic) : ""))
  }
  // The command that presses paste in a window.
  function press(w, pic) {
    const shift = !pic && (Sys.entryFor(w.wayland?.appId ?? "")?.categories.includes("TerminalEmulator") ?? false)
    return "hyprctl dispatch " + Sys.q("hl.dsp.send_shortcut({ mods = \"CTRL" + (shift ? " SHIFT" : "") + "\", key = \"V\", window = \"address:0x" + w.address.replace(/^0x/, "") + "\" })")
  }
  // Empties the history. cliphist counts from 1 again after that, so the old numbers mean nothing.
  function wipe(pics) { Sys.sh("cliphist wipe; rm -rf " + Sys.q(pics)); if (all.length) save(all.map((x) => Object.assign({}, x, { id: "" }))) }
}
