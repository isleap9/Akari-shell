import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import qs.core
// An app's icon by name, or by a ready-made source like the tray's. A plain symbol when there is none.
Item {
  id: root
  property string icon
  property string source
  property int size: 32
  property color tint: "transparent"      // when opaque, draws the icon in this colour
  // Icon names and image URLs both work; a `?path=` query falls back to the file next to the theme icon.
  readonly property string asked: icon || (/^image:\/\/icon\/([^?]+)/.exec(source) ?? [])[1] || ""
  readonly property string folder: {
    const at = icon ? -1 : source.indexOf("?path=")
    return at >= 0 ? source.slice(at + 6) : ""
  }
  readonly property string name: asked ? (folder ? asked.slice(asked.lastIndexOf("/") + 1) : asked) : ""
  readonly property string themed: name ? Quickshell.iconPath(name, true) : ""
  readonly property string beside: {
    if (!folder || themed) return ""
    const f = (folder.endsWith("/") ? folder : folder + "/") + name
    return /^(\/|~)/.test(f) ? "file://" + Cfg.path(f) : Qt.resolvedUrl(f)
  }
  property string found: ""
  readonly property string src: themed || beside || found || (name ? "" : source)
  readonly property bool tinted: tint.a > 0
  implicitWidth: size; implicitHeight: size
  IconImage { visible: !root.tinted && root.src; implicitSize: root.size; source: root.src }
  IconImage {
    visible: root.tinted && root.src; anchors.centerIn: parent; implicitSize: root.size; source: root.src
    layer.enabled: true
    layer.effect: MultiEffect { colorization: 1; colorizationColor: root.tint }
  }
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
