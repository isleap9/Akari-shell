import QtQuick
import QtQuick.Shapes
import qs.core
// The curved piece where the frame meets the screen, for the pictures in Settings. `turn`: 0 top left, 1 top right, 2 bottom right, 3 bottom left.
Item {
  id: root
  property real size: 24
  property int turn: 0
  property color color: Theme.bg
  width: size; height: size
  Shape {
    anchors.fill: parent; rotation: root.turn * 90; preferredRendererType: Shape.CurveRenderer
    ShapePath {
      strokeWidth: -1; fillColor: root.color
      startX: 0; startY: 0
      PathLine { x: root.size; y: 0 }
      PathArc { x: 0; y: root.size; radiusX: root.size; radiusY: root.size; direction: PathArc.Counterclockwise }
      PathLine { x: 0; y: 0 }
    }
  }
}
