import QtQuick
import QtQuick.Shapes
// A filled line for the last minute or so. values: 0 to 1, or anything with `peak` set.
Item {
  id: root
  property var values: []
  property real peak: 1
  property int slots: 50
  property color color: Theme.accent
  function points(close) {
    const n = values.length, out = [], step = width / (slots - 1), from = width - (n - 1) * step
    if (n < 2) return [Qt.point(0, height), Qt.point(0, height)]
    if (close) out.push(Qt.point(from, height))
    for (let i = 0; i < n; i++) out.push(Qt.point(from + i * step, height - 2 - (height - 4) * Math.min(1, values[i] / Math.max(root.peak, 0.0001))))
    if (close) { out.push(Qt.point(width, height)); out.push(Qt.point(from, height)) }
    return out
  }
  Shape {
    anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
    ShapePath { strokeWidth: -1; fillColor: Theme.tint(root.color, 0.18); PathPolyline { path: root.points(true) } }
    ShapePath { strokeWidth: 2; strokeColor: root.color; fillColor: "transparent"; joinStyle: ShapePath.RoundJoin; PathPolyline { path: root.points(false) } }
  }
}
