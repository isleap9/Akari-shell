import QtQuick
import QtQuick.Shapes
import qs.core

// A Material shape: cookie, clover, sunny, burst or circle.
// Changing `kind` or `depth` morphs it, and `turn` rotates the outline without turning what's inside.
Item {
  id: root
  property string kind: Cfg.o.look.shape
  property color color: Theme.primaryC
  property bool crisp: true        // turn off when used as a mask
  property real size: 40
  property real turn: 0
  readonly property var spec: ({ cookie: [9, 0.055], clover: [4, 0.13], sunny: [8, 0.085], burst: [12, 0.07], circle: [9, 0] })[kind] ?? [9, 0.055]
  property real depth: spec[1]
  Behavior on depth { Move { base: 400 } }
  Behavior on color { ColorAnimation { duration: Theme.ms(200) } }
  implicitWidth: size; implicitHeight: size
  Shape {
    anchors.fill: parent
    preferredRendererType: root.crisp ? Shape.CurveRenderer : Shape.GeometryRenderer
    rotation: root.turn
    ShapePath {
      strokeWidth: -1; fillColor: root.color
      PathPolyline {
        path: {
          const out = [], w = root.width, h = root.height, n = root.spec[0], d = root.depth, steps = 144
          for (let i = 0; i <= steps; i++) {
            const a = i / steps * 2 * Math.PI, r = (1 - d + d * Math.cos(n * a)) / 2
            out.push(Qt.point(w / 2 + w * r * Math.sin(a), h / 2 - h * r * Math.cos(a)))
          }
          return out
        }
      }
    }
  }
}
