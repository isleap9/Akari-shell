pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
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
  AiTalk { id: claude; kind: "claude" }
  AiTalk { id: opencode; kind: "opencode" }
  AiServer { id: server }
  Process { id: find; running: true; command: [Sys.tool, "ai", "agents"]; stdout: StdioCollector { onStreamFinished: { root.agents = text.split("\n").filter((x) => x); root.looked = true } } }
}
