import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
// One conversation with Claude Code or OpenCode. `akari ai chat` runs them and says what they may do.
Scope {
  id: root
  required property string kind            // claude | opencode
  readonly property ListModel rows: ListModel {}      // { who: "user" | "assistant", text, steps: one a line, note, pics: one a line }
  property bool busy: false
  property string session: ""
  property string said: ""
  property string trouble: ""
  property bool stopped: false
  readonly property string model: Cfg.o.ai.models[kind] ?? ""
  readonly property string effort: Cfg.o.ai.efforts[kind] ?? ""
  property string used: ""                 // the model that answered last
  property string draft: ""                // what is typed but not sent, kept while the panel is closed
  property var pics: []                    // pictures that go with the next message
  function last(who) { for (let i = rows.count - 1; i >= 0; i--) if (rows.get(i).who === who && rows.get(i).text) return rows.get(i).text; return "" }
  function retry() { const t = last("user"); if (t) ask(t) }
  function put(k, v) { if (rows.count) rows.setProperty(rows.count - 1, k, v) }
  function clear() { stop(); rows.clear(); session = ""; pics = [] }
  // An earlier conversation, from `akari ai sessions`.
  function open(id) { if (busy) return; clear(); session = id; past.command = [Sys.tool, "ai", "history", kind, id]; past.running = true }
  function compact() {
    if (busy || !session) return
    if (kind === "claude") { ask("/compact"); return }
    rows.append({ who: "user", text: "/compact", steps: "", note: "", pics: "" }); rows.append({ who: "assistant", text: "", steps: "", note: "", pics: "" })
    said = ""; trouble = ""; stopped = false; busy = true
    run.message = "/compact"; run.command = [Sys.tool, "ai", "compact", session]; run.stdinEnabled = false; run.running = true
  }
  function stop() { if (busy) { stopped = true; run.running = false } }
  function ask(t) {
    t = t.trim()
    if (busy || run.running || !t) return
    rows.append({ who: "user", text: t, steps: "", note: "", pics: pics.join("\n") }); rows.append({ who: "assistant", text: "", steps: "", note: "", pics: "" })
    said = ""; trouble = ""; stopped = false; busy = true
    run.message = t
    run.command = [Sys.tool, "ai", "chat", kind, Cfg.o.ai.may].concat(session ? ["--session", session] : [], model || effort && Ai.modelOf(kind) ? ["--model", model || Ai.modelOf(kind)] : [], effort ? ["--effort", effort] : [], ...pics.map((p) => ["--file", p]))
    pics = []
    run.stdinEnabled = true; run.running = true
  }
  function part() { if (said && !said.endsWith("\n\n")) said += "\n\n" }
  function step(name, a) {
    const s = a?.command ?? a?.skill ?? a?.name ?? a?.id ?? a?.query ?? a?.url ?? (a?.file_path ?? a?.path ?? a?.filePath ?? a?.pattern ?? "").replace(/^.*\//, "")
    const was = rows.count ? rows.get(rows.count - 1).steps : ""
    put("steps", (was ? was + "\n" : "") + (s ? s.replace(/\s+/g, " ").slice(0, 160) : name.toLowerCase()))
  }
  function refused(n) { if (n) put("note", "Something wasn't allowed here. The terminal button continues this chat where you can approve it.") }
  function read(l) {
    let e
    try { e = JSON.parse(l) } catch (x) { return }
    if (kind === "claude") {
      if (e.parent_tool_use_id) return
      if (e.session_id) session = e.session_id
      if (e.type === "system" && e.subtype === "init" && e.model) used = e.model
      // /context also lists every skill and tool, which is a very long table: only its first part is kept, further down.
      if (e.type === "stream_event") {
        if (e.event.type === "content_block_start" && e.event.content_block.type === "text") part()
        else if (e.event.type === "content_block_delta" && e.event.delta.type === "text_delta") said += e.event.delta.text
      } else if (e.type === "assistant") { for (const c of e.message.content) if (c.type === "tool_use") step(c.name, c.input) }
      else if (e.type === "result") { if (!said.trim() && !e.is_error) said = (e.result ?? "").split(/\n### (?!Estimated)/)[0]; if (e.is_error) trouble = e.result || (e.errors ?? []).join("\n") || "Claude Code stopped with an error"; refused(e.permission_denials?.length) }
    } else {
      if (e.sessionID) session = e.sessionID
      if (e.type === "text") { part(); said += e.part.text }
      else if (e.type === "tool_use") { step(e.part.tool, e.part.state.input); refused((e.part.state.error ?? "").startsWith("Permission denied")) }
      else if (e.type === "error") trouble = e.error?.message ?? e.error?.data?.message ?? "OpenCode stopped with an error"
    }
  }
  // A few times a second is enough: every change lays the whole answer out again.
  Timer { running: root.busy; interval: 80; repeat: true; onTriggered: root.put("text", root.said) }
  Process {
    id: run
    property string message
    onStarted: if (stdinEnabled) { write(message); stdinEnabled = false }
    stdout: SplitParser { onRead: (l) => root.read(l) }
    stderr: StdioCollector { id: err }
    onExited: (code) => {
      root.busy = false
      AiUsage.fresh(20)
      root.put("text", root.said.trim())
      if (root.stopped) root.put("note", "Stopped")
      else if (root.trouble || code) root.put("note", root.trouble || err.text.trim().split("\n").slice(-3).join("\n") || "It stopped with error " + code)
      else if (message === "/compact") root.put("note", "The chat so far was summarised to make room. You can go on as before.")
      else if (!root.said.trim()) root.put("note", "It gave no answer")
    }
  }
  Process {
    id: past
    stdout: StdioCollector { onStreamFinished: { try { for (const r of JSON.parse(text)) root.rows.append({ who: r.who, text: r.text, steps: r.steps, note: "", pics: "" }) } catch (e) { root.session = "" } } }
  }
}
