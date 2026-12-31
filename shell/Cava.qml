pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
// Audio levels from cava, only while something shows them.
Singleton {
  id: root
  property int users: 0
  readonly property int count: 32
  property var bars: Array(count).fill(0)
  Process {
    running: root.users > 0
    command: ["sh", "-c", "printf '[general]\\nbars=32\\nframerate=45\\n[output]\\nmethod=raw\\nraw_target=/dev/stdout\\ndata_format=ascii\\nascii_max_range=100\\n[smoothing]\\nnoise_reduction=70\\n' > \"${XDG_RUNTIME_DIR:-/tmp}/akari-cava\" && exec cava -p \"${XDG_RUNTIME_DIR:-/tmp}/akari-cava\""]
    stdout: SplitParser { onRead: (l) => { const v = l.split(";"); if (v.length >= root.count) root.bars = v.slice(0, root.count).map((x) => +x / 100) } }
    onRunningChanged: if (!running) root.bars = Array(root.count).fill(0)
  }
}
