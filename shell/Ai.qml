pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
// A chat with any OpenAI-compatible server. The default is Ollama on this PC, so nothing leaves it.
// A key for an online service goes in ~/.config/akari/ai.key, never in settings.json.
Singleton {
  id: root
  property var talk: []            // [{ who: "user" | "assistant", text }], gone after a restart
  property bool busy: false
  property string key: ""
  property var req: null
  FileView { path: Cfg.dir + "/ai.key"; printErrors: false; watchChanges: true; onFileChanged: reload(); onLoaded: root.key = text().trim() }
  function clear() { if (req) req.abort(); req = null; busy = false; talk = [] }
  function ask(t) {
    if (busy || !t.trim()) return
    const asked = talk.concat([{ who: "user", text: t.trim() }])
    talk = asked.concat([{ who: "assistant", text: "" }]); busy = true
    const x = req = new XMLHttpRequest()
    const say = (s) => talk = asked.concat([{ who: "assistant", text: s }])
    x.onreadystatechange = () => {
      if (x !== root.req) return
      if (x.readyState === XMLHttpRequest.LOADING || x.readyState === XMLHttpRequest.DONE) {
        let out = ""
        for (const l of x.responseText.split("\n")) if (l.startsWith("data: ") && !l.includes("[DONE]")) try { out += JSON.parse(l.slice(6)).choices?.[0]?.delta?.content ?? "" } catch (e) {}
        if (out) say(out.replace(/<think>[\s\S]*?(<\/think>|$)/, "").trim())
        if (x.readyState === XMLHttpRequest.DONE) { busy = false; if (!out) say(x.status === 0 ? "No answer from " + Cfg.o.ai.url + ". Start Ollama, or change the server in Settings > Assistant" : x.status === 401 ? "The server refused the key in ~/.config/akari/ai.key" : x.status === 404 ? "The server doesn't have the model " + Cfg.o.ai.model : "The server answered with error " + x.status) }
      }
    }
    x.open("POST", Cfg.o.ai.url.replace(/\/$/, "") + "/chat/completions")
    x.setRequestHeader("Content-Type", "application/json")
    if (key) x.setRequestHeader("Authorization", "Bearer " + key)
    x.send(JSON.stringify({ model: Cfg.o.ai.model, stream: true, messages: [{ role: "system", content: "You are a helpful assistant inside a Linux desktop. Answer briefly, in plain text." }].concat(asked.map((m) => ({ role: m.who, content: m.text }))) }))
  }
}
