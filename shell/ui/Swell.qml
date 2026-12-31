import QtQuick
import QtQuick.Shapes
import qs.core
// The frame's slider: a filled part, a tall handle and the rest of the track. `wavy` ripples while `moving`.
Item {
  id: root
  property var hue: Theme          // or Cover, for the colours of the album cover
  property string label
  property real value: 0
  property bool wavy: false
  property bool moving: false
  property bool live: true         // tells every step while you drag, not only the end
  property real h: 12
  property real round: 12          // of the outer ends
  signal moved(real value)
  implicitHeight: h; implicitWidth: 200
  Accessible.role: Accessible.Slider
  Accessible.name: root.label || root.icon || "Slider"
  Accessible.description: Math.round(root.shown * 100) + "%"
  property real held: 0
  readonly property real part: Math.max(0, Math.min(1, ma.pressed ? held : value || 0))
  property real shown: part
  Behavior on shown { enabled: !ma.pressed; Move { base: 440 } }
  readonly property real edge: (width - 12) * Math.max(0, Math.min(1, shown))
  readonly property color ink: enabled ? root.hue.accent : Theme.tint(Theme.fg, 0.38)
  property real phase: 0
  NumberAnimation on phase { running: root.wavy && root.moving && root.visible && Cfg.o.motion.speed > 0; from: 0; to: 2 * Math.PI; duration: 2000; loops: Animation.Infinite }
  Rectangle { visible: !root.wavy; width: root.edge; height: root.h; color: root.ink; topLeftRadius: Math.min(root.round, root.h / 2); bottomLeftRadius: topLeftRadius; topRightRadius: 2; bottomRightRadius: 2 }
  Shape {
    visible: root.wavy; anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
    ShapePath {
      strokeWidth: root.h * 0.7; strokeColor: root.ink; fillColor: "transparent"; capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
      PathPolyline {
        path: {
          const out = [], pad = root.h * 0.35, end = Math.max(pad + 0.1, root.edge - pad), n = Math.max(2, Math.ceil((end - pad) / 3)), w = 10 * Math.PI / Math.max(1, root.width - 12)
          for (let i = 0; i <= n; i++) { const x = pad + (end - pad) * i / n; out.push(Qt.point(x, root.h / 2 + root.h * 0.3 * Math.sin(x * w - root.phase))) }
          return out
        }
      }
    }
  }
  Rectangle { x: root.edge + 4; anchors.verticalCenter: parent.verticalCenter; width: 4; radius: 2; color: root.ink; readonly property real t: Math.max(0, Math.min(1, (root.h - 12) / 16)); height: root.h * (ma.pressed ? 3.5 - 2 * t : 3 - 1.8 * t); Behavior on height { Move { base: 260 } } }
  Rectangle {
    x: root.edge + 12; width: Math.max(0, root.width - x); height: root.h; color: root.enabled ? root.hue.secondC : Theme.tint(Theme.fg, 0.1)
    topRightRadius: Math.min(root.round, root.h / 2); bottomRightRadius: topRightRadius; topLeftRadius: 2; bottomLeftRadius: 2
    Rectangle { visible: parent.width > 10; width: 4; height: 4; radius: 2; color: root.ink; anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter } }
  }
  MouseArea {
    id: ma
    anchors.centerIn: parent; width: parent.width; height: Math.max(36, root.h); preventStealing: true; cursorShape: Qt.PointingHandCursor
    function put(x) { root.held = Math.max(0, Math.min(1, x / width)); if (root.live) root.moved(root.held) }
    onPressed: (e) => put(e.x)
    onPositionChanged: (e) => put(e.x)
    onReleased: root.moved(root.held)
  }
}
