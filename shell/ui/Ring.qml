import QtQuick
import QtQuick.Shapes
import qs.core
// A round gauge with an icon in the middle.
Item {
  id: root
  property real value: 0            // 0 to 1
  property string icon
  property int size: 26
  property real line: 2.5
  property color color: Theme.secondInk
  property color track: Theme.secondC
  property color ink: color
  property bool on: true
  property real shown: Math.min(1, Math.max(0, value))
  property bool eased: true      // off in the bar: each animated frame there redraws the whole screen
  Behavior on shown { enabled: root.eased; NumberAnimation { duration: Theme.ms(500); easing.type: Easing.OutCubic } }
  implicitWidth: size; implicitHeight: size
  component Arc: ShapePath {
    id: arc
    property real from; property real sweep
    fillColor: "transparent"; strokeWidth: root.line; capStyle: ShapePath.RoundCap
    PathAngleArc { centerX: root.width / 2; centerY: root.height / 2; radiusX: (root.width - root.line) / 2; radiusY: radiusX; startAngle: arc.from; sweepAngle: arc.sweep }
  }
  Shape {
    anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
    id: dial
    readonly property real gap: root.shown > 0.02 && root.shown < 0.98 ? 22 : 0
    Arc { strokeColor: root.shown > 0.98 ? "transparent" : root.track; from: -90 + 360 * root.shown + dial.gap; sweep: Math.max(0, 360 * (1 - root.shown) - 2 * dial.gap) }
    Arc { strokeColor: root.shown < 0.005 ? "transparent" : root.color; from: -90; sweep: 360 * root.shown }
  }
  Icon { visible: root.icon; anchors.centerIn: parent; name: root.icon; size: Math.round(root.size * 0.58); on: root.on; color: root.ink }
}
