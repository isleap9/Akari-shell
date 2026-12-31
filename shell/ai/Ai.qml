pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
// The chat panel's conversations, one for each assistant. They go on while the panel is closed, and are gone after a restart.
Singleton {
  id: root
  property var agents: []          // which of the two are installed
  readonly property var kinds: [["claude", "Claude"], ["opencode", "OpenCode"], ["server", /:11434\b/.test(Cfg.o.ai.url) ? "Ollama" : "Server"]]
  readonly property string who: { const w = Cfg.o.ai.chat; return w !== "auto" ? w : agents.includes(Cfg.o.ai.agent) ? Cfg.o.ai.agent : agents[0] ?? "server" }
  readonly property var talk: ({ claude: claude, opencode: opencode, server: server })[who] ?? server
  readonly property bool missing: who !== "server" && looked && !agents.includes(who)
  property bool looked: false
  function look() { find.running = true }
  // Goes on in a terminal, where the agent can ask for permission.
  function terminal() { if (talk.session) Sys.sh(Cfg.o.apps.terminal + " " + [Sys.tool, "ai", "resume", who, talk.session].map(Sys.q).join(" ")) }
  function copy(t) { if (t) Sys.sh("printf %s " + Sys.q(t) + " | wl-copy") }

  // ---- models and earlier chats, looked up when someone asks for them ----
  property var known: ({})         // by assistant: { default, models: [{ id, name, from, efforts }] }
  property var chats: []           // [{ id, at, title }], newest first
  readonly property bool loading: ask.running || old.running
  readonly property var models: known[who]?.models ?? []
  function modelOf(kind) { return known[kind]?.default ?? "" }
  readonly property var efforts: models.find((m) => m.id === (talk.model || modelOf(who)))?.efforts ?? (who === "claude" ? models[0]?.efforts : null) ?? []
  function nice(id) { return models.find((m) => m.id === id)?.name ?? id.replace(/^.*\//, "") }
  function keep(k, v) { Cfg.set("ai." + k, Object.assign({}, Cfg.o.ai[k], { [who]: v })) }
  function setModel(id) { keep("models", id); if (talk.effort && !efforts.includes(talk.effort)) keep("efforts", "") }
  function setEffort(e) { keep("efforts", e) }
  function loadModels() {
    const w = who
    if (known[w]?.models.length || ask.running) return
    if (w === "server") { server.list((l) => root.known = Object.assign({}, root.known, { server: { default: "", models: l } })); return }
    ask.kind = w; ask.command = [Sys.tool, "ai", "models", w]; ask.running = true
  }
  function loadChats() { chats = []; old.running = false; if (who === "server") return; old.command = [Sys.tool, "ai", "sessions", who]; old.running = true }
  onWhoChanged: { chats = []; if (talk.effort || talk.model) loadModels() }
  Component.onCompleted: if (talk.effort || talk.model) loadModels()
  Process { id: ask; property string kind; stdout: StdioCollector { onStreamFinished: try { root.known = Object.assign({}, root.known, { [ask.kind]: JSON.parse(text) }) } catch (e) {} } }
  Process { id: old; stdout: StdioCollector { onStreamFinished: try { root.chats = JSON.parse(text) } catch (e) {} } }

  // ---- pictures ----
  // how = screen: an area you draw, file: from a window, clip: what you copied. The first two need the panel out of the way.
  property var to: null
  property bool back: false
  signal noPicture()
  function attach(how) {
    if (shot.running) return
    to = talk; back = how !== "clip"
    shot.command = ["sh", "-c", `d="\${XDG_RUNTIME_DIR:-/tmp}/akari-chat"; mkdir -p -m 700 "$d"; f="$d/$(date +%s%N)"
      case $1 in
        screen) sleep 0.6; a=$(slurp) || exit 1; grim -t jpeg -q 90 -g "$a" "$f.jpg" && echo "$f.jpg" ;;
        file) zenity --file-selection --multiple --separator="$(printf '\\nx')" --title="Add pictures" --file-filter="Pictures | *.png *.jpg *.jpeg *.webp *.gif *.PNG *.JPG *.JPEG" 2>/dev/null | sed '2,$s/^x//' ;;
        clip) t=$(wl-paste -l | grep -m1 -E '^image/(png|jpeg|webp|gif)$') || exit 1; wl-paste -t "$t" > "$f.\${t#image/}" && echo "$f.\${t#image/}" ;;
      esac`, "sh", how]
    shot.running = true
  }
  Process {
    id: shot
    stdout: StdioCollector { id: got }
    onExited: (code) => {
      const l = got.text.split("\n").filter((x) => x)
      if (l.length) root.to.pics = root.to.pics.concat(l).slice(0, 6); else root.noPicture()
      if (root.back) Sys.sh("qs -c akari ipc call shell panel ai")
    }
  }

  AiTalk { id: claude; kind: "claude" }
  AiTalk { id: opencode; kind: "opencode" }
  AiServer { id: server }
  Process { id: find; running: true; command: [Sys.tool, "ai", "agents"]; stdout: StdioCollector { onStreamFinished: { root.agents = text.split("\n").filter((x) => x); root.looked = true } } }
}
