import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
// An app's icon by name, or by a ready-made source like the tray's. A plain symbol when there is none.
Item {
  id: root
  property string icon
  property string source
  property int size: 32
  readonly property string name: icon || (/^image:\/\/icon\/([^?]+)$/.exec(source) ?? [])[1] || ""
  readonly property string themed: name ? Quickshell.iconPath(name, true) : source
  property string found: ""
  readonly property string src: themed || found
  implicitWidth: size; implicitHeight: size
  IconImage { visible: root.src; implicitSize: root.size; source: root.src }
  Icon { visible: !root.src; anchors.centerIn: parent; name: "deployed_code"; size: Math.round(root.size * 0.8); color: Theme.dim }

  // Qt doesn't see icons that were installed after the shell started, so look for the file itself.
  function seek() { found = ""; if (name && !themed && !name.includes("/")) look.running = true }
  onNameChanged: seek()
  Component.onCompleted: seek()
  Process {
    id: look
    property string asked: ""
    command: ["sh", "-c", `find -L "$HOME/.local/share/icons/hicolor" /usr/share/icons/hicolor /usr/share/pixmaps \\( -name "$1.svg" -o -name "$1.png" \\) 2>/dev/null | sort -rV | awk '/\\.svg$/ { print; f = 1; exit } !p { p = $0 } END { if (!f && p) print p }'`, "sh", root.name]
    onStarted: asked = root.name
    onExited: if (asked !== root.name) root.seek()
    stdout: StdioCollector { onStreamFinished: { const f = text.trim(); if (f && look.asked === root.name) root.found = "file://" + f } }
  }
}
