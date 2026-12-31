import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs.core
import qs.settings.pieces
// Settings > AI: links the repo's skills folder into ~/.claude/skills, which Claude Code and OpenCode both read.
ColumnLayout {
  id: root
  spacing: 2
  property var skills: []              // [name, "installed" | "missing" | "taken"]
  readonly property int added: skills.filter((s) => s[1] === "installed").length
  readonly property var taken: skills.filter((s) => s[1] === "taken").map((s) => s[0])
  function change(how) { work.command = [Sys.tool, "skills", how]; work.running = true }
  Process { id: state; running: true; command: [Sys.tool, "skills", "list"]; stdout: StdioCollector { onStreamFinished: root.skills = text.split("\n").filter((x) => x).map((x) => x.trim().split(/\s+/)) } }
  Process { id: work; onExited: state.running = true }
  SetRow {
    first: true; last: true; icon: "school"
    title: !root.skills.length ? "Looking…" : root.added === root.skills.length ? "Installed" : root.added ? root.added + " of " + root.skills.length + " installed" : "Not installed"
    hint: root.taken.length ? "Something else already uses " + root.taken.join(", ") + " in ~/.claude/skills" : "They teach Claude Code and OpenCode how this shell works, in every folder"
    SetTap { visible: root.added > 0; tone: "text"; text: "Remove"; label: "Remove the skills"; onClicked: root.change("remove") }
    SetTap { visible: root.skills.some((s) => s[1] === "missing"); text: "Install"; label: "Install the skills"; onClicked: root.change("install") }
  }
}
