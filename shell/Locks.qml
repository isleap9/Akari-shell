pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Caps lock and num lock, read from the keyboards' lights. Hyprland sends no event for them, so this looks twice a second,
// and only while something shows them (`users`).
Singleton {
  id: root
  property int users: 0
  property bool caps: false
  property bool num: false
  Process {
    running: root.users > 0 && !lights.model.length
    command: ["sh", "-c", "ls -d /sys/class/leds/*::capslock /sys/class/leds/*::numlock 2>/dev/null"]
    stdout: StdioCollector { onStreamFinished: lights.model = text.trim().split("\n").filter((x) => x) }
  }
  Variants {
    id: lights
    model: []
    FileView { required property string modelData; path: modelData + "/brightness"; printErrors: false; readonly property bool lit: Number(text()) > 0; readonly property bool caps: modelData.endsWith("capslock") }
  }
  Timer {
    interval: 500; repeat: true; running: root.users > 0 && lights.model.length > 0
    onTriggered: {
      let c = false, n = false
      for (const f of lights.instances) { if (f.lit) f.caps ? c = true : n = true; f.reload() }
      root.caps = c; root.num = n
    }
  }
}
