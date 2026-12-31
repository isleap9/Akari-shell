import QtQuick
import qs.core

// Quiet volume slider for the game bar: plain rectangles, no animation.
Item {
  id: root
  property real value: 0
  property real from: 0
  property real to: 1
  property bool interactive: true
  signal moved(real value)
  readonly property real pos: Math.max(0, Math.min(1, (value - from) / Math.max(0.0001, to - from)))
  implicitWidth: 120
  implicitHeight: 28
  Rectangle { id: track; x: 0; y: (root.height - height) / 2; width: root.width; height: 6; radius: 3; color: Theme.ctl }
  Rectangle { x: 0; y: track.y; width: track.width * root.pos; height: track.height; radius: track.radius; color: root.interactive ? Theme.accent : Theme.dim }
  Rectangle { x: Math.max(0, Math.min(root.width - width, track.width * root.pos - width / 2)); y: (root.height - height) / 2; width: 14; height: 14; radius: 7; color: root.interactive ? Theme.accent : Theme.dim }
  MouseArea {
    anchors.fill: parent
    enabled: root.interactive
    preventStealing: true
    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
    function put(x) {
      const f = Math.max(0, Math.min(1, x / Math.max(1, root.width)))
      const v = root.from + f * (root.to - root.from)
      root.moved(Math.round(v * 100) / 100)
    }
    onPressed: (e) => put(e.x)
    onPositionChanged: (e) => { if (pressed) put(e.x) }
  }
}
