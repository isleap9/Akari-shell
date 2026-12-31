import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import Quickshell.Widgets
import qs.core
import qs.services
import qs.settings.pieces
import qs.ui
// Settings > App launcher: a preview of the hero picture, and a button to choose your own.
ColumnLayout {
  id: root
  spacing: 10
  readonly property var c: Cfg.o.launcher
  readonly property string source: {
    if (root.c.hero === "wallpaper") return Walls.still ? "file://" + Walls.still : ""
    if (root.c.hero === "custom") { const p = (root.c.heroImage ?? "").trim(); if (p) return /^(file|https?):\/\//.test(p) ? p : "file://" + Cfg.path(p) }
    return ""
  }
  readonly property string hint: root.c.hero === "" ? "No hero image"
    : root.c.hero === "custom" && !((root.c.heroImage ?? "").trim()) ? "Choose a picture"
    : pic.status === Image.Error ? "Picture not found"
    : root.c.hero === "wallpaper" && !Walls.still ? "No wallpaper yet" : ""
  Process {
    id: pick
    command: ["sh", "-c", `command -v zenity >/dev/null || { notify-send -a Akari "Can't choose a picture" "Install zenity to pick a picture"; exit 1; }
      zenity --file-selection --title="Choose a hero picture" --file-filter="Pictures | *.png *.jpg *.jpeg *.webp *.bmp *.gif *.svg *.PNG *.JPG *.JPEG *.WEBP" 2>/dev/null`]
    stdout: StdioCollector { onStreamFinished: { const p = text.trim(); if (p) { Cfg.set("launcher.heroImage", p); Cfg.set("launcher.hero", "custom") } } }
  }
  ClippingRectangle {
    Layout.fillWidth: true
    implicitHeight: Math.min(200, Math.max(72, root.c.heroHeight))
    radius: Math.min(20, Theme.radius)
    color: Theme.card
    Image {
      id: pic
      anchors.fill: parent
      source: root.source; asynchronous: true; fillMode: Image.PreserveAspectCrop; sourceSize.width: 1200
      opacity: status === Image.Ready ? 1 : 0
      Behavior on opacity { Ease { slow: true } }
    }
    Column {
      visible: pic.status !== Image.Ready
      anchors.centerIn: parent; spacing: 4
      Icon { anchors.horizontalCenter: parent.horizontalCenter; name: pic.status === Image.Error ? "broken_image" : "image"; size: 32; color: Theme.dim }
      Say { visible: !!root.hint; anchors.horizontalCenter: parent.horizontalCenter; text: root.hint; pt: 12; color: Theme.dim }
    }
  }
  RowLayout {
    Layout.alignment: Qt.AlignHCenter; Layout.bottomMargin: 4; spacing: 8
    SetWide { icon: "photo_library"; text: root.c.hero === "custom" ? "Choose another picture" : "Choose a picture"; onClicked: if (!pick.running) pick.running = true }
  }
}
