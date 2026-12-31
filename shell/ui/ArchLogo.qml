import QtQuick
import QtQuick.Shapes
import qs.core
// The Arch mark in one colour, for the launcher button of the frame bar.
Item {
  id: root
  property int size: 20
  property color color: Theme.third
  implicitWidth: size; implicitHeight: size
  Shape {
    width: 24; height: 24; scale: root.size / 24; transformOrigin: Item.TopLeft
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
      strokeWidth: -1; fillColor: root.color
      PathSvg { path: "M12 1.5 C10.5 5.5 6 15 1.8 22.2 C4.6 20.6 7 19.6 9.4 19.1 C9 15.8 10.2 13.2 12 13.2 C13.8 13.2 15 15.8 14.6 19.1 C17 19.6 19.4 20.6 22.2 22.2 C18 15 13.5 5.5 12 1.5 Z" }
    }
  }
}
