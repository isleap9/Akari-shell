import QtQuick
import Quickshell
import Quickshell.Io
// A conversation with any OpenAI-compatible server. The default is Ollama on this PC, so nothing leaves it.
// A key for an online service goes in ~/.config/akari/ai.key, never in settings.json.
Scope {
  id: root
  readonly property string kind: "server"
  readonly property ListModel rows: ListModel {}
  property bool busy: false
  readonly property string session: ""
  property string key: ""
  property var req: null
  FileView { path: Cfg.dir + "/ai.key"; printErrors: false; watchChanges: true; onFileChanged: reload(); onLoaded: root.key = text().trim() }
  function put(k, v) { if (rows.count) rows.setProperty(rows.count - 1, k, v) }
  function stop() { if (!busy) return; const x = req; req = null; busy = false; x.abort(); put("note", "Stopped") }
  function clear() { stop(); rows.clear() }
  function ask(t) {
    if (busy || !t.trim()) return
    rows.append({ who: "user", text: t.trim(), steps: "", note: "" })
    const asked = []
    for (let i = 0; i < rows.count; i++) { const r = rows.get(i); if (r.text) asked.push({ role: r.who, content: r.text }) }
    rows.append({ who: "assistant", text: "", steps: "", note: "" }); busy = true
    const x = req = new XMLHttpRequest()
    x.onreadystatechange = () => {
      if (x !== root.req || (x.readyState !== XMLHttpRequest.LOADING && x.readyState !== XMLHttpRequest.DONE)) return
      let out = ""
      for (const l of x.responseText.split("\n")) if (l.startsWith("data: ") && !l.includes("[DONE]")) try { out += JSON.parse(l.slice(6)).choices?.[0]?.delta?.content ?? "" } catch (e) {}
      if (out) put("text", out.replace(/<think>[\s\S]*?(<\/think>|$)/, "").trim())
      if (x.readyState === XMLHttpRequest.DONE) { busy = false; if (!out) put("note", x.status === 0 ? "No answer from " + Cfg.o.ai.url + ". Start Ollama, or change the server in Settings > AI" : x.status === 401 ? "The server refused the key in ~/.config/akari/ai.key" : x.status === 404 ? "The server doesn't have the model " + Cfg.o.ai.model : "The server answered with error " + x.status) }
    }
    x.open("POST", Cfg.o.ai.url.replace(/\/$/, "") + "/chat/completions")
    x.setRequestHeader("Content-Type", "application/json")
    if (key) x.setRequestHeader("Authorization", "Bearer " + key)
    x.send(JSON.stringify({ model: Cfg.o.ai.model, stream: true, messages: [{ role: "system", content: "You are a helpful assistant inside a Linux desktop. Answer briefly, in plain text." }].concat(asked) }))
  }
}
