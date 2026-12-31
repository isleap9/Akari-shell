import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
// A row with a text field, and a button to browse for a file when `browse` is set.
SetRow {
  id: root
  property alias value: input.value
  property alias placeholder: input.hint
  property bool browse
  signal edited(string text)
  air: 28
  Undo { row: root }
  Process {
    id: pick
    command: ["sh", "-c", `command -v zenity >/dev/null || { notify-send -a Akari "Can't choose a picture" "Install zenity to pick a picture"; exit 1; }
      zenity --file-selection --title="Choose a picture" --file-filter="Pictures | *.png *.jpg *.jpeg *.webp *.bmp *.gif *.svg *.PNG *.JPG *.JPEG *.WEBP" 2>/dev/null`]
    stdout: StdioCollector { onStreamFinished: { const p = text.trim(); if (p) root.edited(p) } }
  }
  SetInput { id: input; name: root.title; Layout.preferredWidth: root.browse ? 170 : 250; Layout.maximumWidth: Math.max(90, root.width / 2 - (root.browse ? 60 : 20)); onAccepted: (t) => root.edited(t) }
  SetTap { visible: root.browse; tone: "tonal"; icon: "folder_open"; text: "Browse"; label: "Browse for a picture"; pt: 11; size: 20; onClicked: if (!pick.running) pick.running = true }
}
