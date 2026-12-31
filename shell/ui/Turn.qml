import QtQuick
import QtQuick.Shapes
import qs.core
// A progress arc with a gap before its track. `wavy` ripples, and flows while `moving`.
Item {
  id: root
  property real value: 0
  property real from: -90
  property real sweep: 360
  property real line: 8
  property real gap: 8
  property color color: Theme.accent
  property color track: Theme.secondC
  property bool wavy: false
  property bool moving: false
  property real size: 48
  implicitWidth: size; implicitHeight: size
  property real shown: Math.max(1 / 360, Math.min(1, value || 0))
  property real phase: 0
  Behavior on shown { Move { base: 440 } }
  NumberAnimation on phase { running: root.wavy && root.moving && root.visible && Cfg.o.motion.speed > 0; from: 0; to: 2 * Math.PI; duration: 2000; loops: Animation.Infinite }
  readonly property real r: (Math.min(width, height) - line * (wavy ? 2 : 1)) / 2
  readonly property real slack: (gap + line) / Math.max(1, r) * 180 / Math.PI
  readonly property real rest: sweep * (1 - shown) - slack * (sweep < 360 ? 1 : 2)
  Shape {
    anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
    ShapePath {
      strokeWidth: root.line; strokeColor: root.rest > 0.5 ? root.track : "transparent"; fillColor: "transparent"; capStyle: ShapePath.RoundCap
      PathAngleArc { centerX: root.width / 2; centerY: root.height / 2; radiusX: root.r; radiusY: root.r; startAngle: root.from + root.shown * root.sweep + root.slack; sweepAngle: Math.max(0.1, root.rest) }
    }
    ShapePath {
      strokeWidth: root.line; strokeColor: root.color; fillColor: "transparent"; capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
      PathPolyline {
        path: {
          const out = [], end = root.sweep * root.shown, n = Math.max(2, Math.ceil(end / 2)), amp = root.wavy ? root.line / 2 : 0
          for (let i = 0; i <= n; i++) { const d = end * i / n, a = (root.from + d) * Math.PI / 180, r = root.r + amp * Math.sin(d / root.sweep * 16 * Math.PI - root.phase); out.push(Qt.point(root.width / 2 + r * Math.cos(a), root.height / 2 + r * Math.sin(a))) }
          return out
        }
      }
    }
  }
}
