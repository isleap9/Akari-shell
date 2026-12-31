pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Caps lock, read from the keyboards' lights. Hyprland sends no event for it, so this looks often,
// and only while something shows it (`users`).
Singleton {
  id: root
  property int users: 0
  property bool caps: false
  Process {
    running: root.users > 0 && !lights.model.length
    command: ["sh", "-c", "ls -d /sys/class/leds/*::capslock 2>/dev/null"]
    stdout: StdioCollector { onStreamFinished: lights.model = text.trim().split("\n").filter((x) => x) }
  }
  Variants {
    id: lights
    model: []
    FileView { required property string modelData; path: modelData + "/brightness"; printErrors: false; readonly property bool lit: Number(text()) > 0 }
  }
  Timer {
    interval: 200; repeat: true; running: root.users > 0 && lights.model.length > 0
    onTriggered: {
      let c = false
      for (const f of lights.instances) { if (f.lit) c = true; f.reload() }
      root.caps = c
    }
  }
}
