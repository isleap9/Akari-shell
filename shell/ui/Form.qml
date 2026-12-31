import QtQuick
import QtQuick.Shapes
import qs.core
import "Forms.js" as Forms
// One of Material's own shapes, by name (see Forms.js). A new `kind` morphs into place; `turn` rotates only the outline.
Item {
  id: root
  property string kind: "circle"
  property color color: Theme.primaryC
  property real size: 40
  property real turn: 0
  property bool crisp: true        // turn off when used as a mask
  property var from: Forms.radii(kind)
  property var to: Forms.radii(kind)
  property real mix: 1
  implicitWidth: size; implicitHeight: size
  onKindChanged: { const m = Math.max(0, Math.min(1, mix)), a = from, b = to; from = b.map((v, i) => a[i] + (v - a[i]) * m); to = Forms.radii(kind); morph.restart() }
  Move { id: morph; target: root; property: "mix"; from: 0; to: 1; base: 440 }
  Behavior on color { ColorAnimation { duration: Theme.ms(200) } }
  // How far the outline is from the middle, in a direction in degrees clockwise from the top.
  function reach(deg) { const i = Math.round((((deg - turn) % 360) + 360) % 360 / 2) % 180; return (from[i] + (to[i] - from[i]) * mix) * width }
  Shape {
    anchors.fill: parent; rotation: root.turn
    preferredRendererType: root.crisp ? Shape.CurveRenderer : Shape.GeometryRenderer
    ShapePath {
      strokeWidth: -1; fillColor: root.color
      PathPolyline {
        path: {
          const out = [], w = root.width, h = root.height, a = root.from, b = root.to, m = root.mix
          for (let i = 0; i <= 180; i++) { const k = i % 180, r = a[k] + (b[k] - a[k]) * m, t = k / 90 * Math.PI; out.push(Qt.point(w / 2 + w * r * Math.sin(t), h / 2 - h * r * Math.cos(t))) }
          return out
        }
      }
    }
  }
}
