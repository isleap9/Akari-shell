import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs.bar
import qs.core
import qs.settings.pieces
// Settings > AI: hands a request to Claude Code or OpenCode in a terminal. bin/akari does the work.
ColumnLayout {
  id: root
  spacing: 2
  property var agents: []              // which of the two are installed
  property bool looked: false
  property bool last: true
  Process { running: true; command: [Sys.tool, "ai", "agents"]; stdout: StdioCollector { onStreamFinished: { root.agents = text.split("\n").filter((x) => x); root.looked = true } } }

  SetEmpty { visible: root.looked && !root.agents.length; first: true; last: root.last; icon: "smart_toy"; text: "Install Claude Code or OpenCode to use this" }
  Repeater {
    model: root.agents.length ? [["theme", "palette", "Make a theme", "Colours from a mood, a picture or a name", "e.g. foggy pines"], ["look", "style", "Make a whole look", "Bar, shapes, fonts, motion and colours", "e.g. calm and square"], ["bar", "toolbar", "Make a bar", "Describe any shape. It lands in Bar, More bars", "e.g. neon blades"], ["ask", "auto_fix_high", "Change something", "Anything in the shell, or find out what's wrong", "e.g. hide the dock"]] : []
    SetRow {
      id: row
      required property var modelData
      required property int index
      first: index === 0; last: index === 3 && root.last; air: 28
      icon: modelData[1]; title: modelData[2]; hint: modelData[3]
      SetInput { id: want; name: row.title; hint: row.modelData[4]; Layout.preferredWidth: Math.min(250, root.width / 3); onReturned: start.clicked() }
      SetTap { id: start; tone: "tonal"; icon: "arrow_forward"; size: 20; label: row.title; onClicked: { Sys.askAi(row.modelData[0], want.text); want.clear() } }
    }
  }
}
