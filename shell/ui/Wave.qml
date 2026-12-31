import QtQuick
import QtQuick.Shapes
import qs.core
// Material's wavy progress bar. The wave flows while `active` and flattens when it isn't. Drag to seek.
Item {
  id: root
  property var hue: Theme          // or Cover, for the colours of the album cover
  property real value: 0          // 0 to 1
  property bool active: false
  property color color: root.hue.accent
  property color track: root.hue.secondC
  signal moved(real value)
  implicitHeight: 28; implicitWidth: 200
  property real amp: active ? 3.2 : 0
  property real phase: 0
  readonly property real shown: ma.pressed ? held : value
  property real held: 0
  readonly property real edge: Math.max(3, width * Math.min(1, Math.max(0, shown)))
  Behavior on amp { NumberAnimation { duration: Theme.ms(400) } }
  NumberAnimation on phase { running: root.active && root.visible && Cfg.o.motion.speed > 0; from: 0; to: 2 * Math.PI; duration: 1600; loops: Animation.Infinite }
  Shape {
    anchors.fill: parent
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
      strokeWidth: 4; strokeColor: root.color; fillColor: "transparent"; capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
      PathPolyline { path: { const out = [], mid = root.height / 2; for (let x = 2; x <= root.edge; x += 3) out.push(Qt.point(x, mid + root.amp * Math.sin(x / 6 - root.phase))); out.push(Qt.point(root.edge, mid + root.amp * Math.sin(root.edge / 6 - root.phase))); return out } }
    }
  }
  Rectangle { x: root.edge + 10; width: Math.max(0, root.width - x); height: 4; radius: 2; anchors.verticalCenter: parent.verticalCenter; color: root.track }
  Rectangle { visible: root.enabled; x: root.edge + 1; width: 4; height: 18; radius: 2; anchors.verticalCenter: parent.verticalCenter; color: root.color }
  MouseArea {
    id: ma
    anchors.fill: parent; cursorShape: Qt.PointingHandCursor; preventStealing: true
    function at(x) { return Math.min(1, Math.max(0, x / width)) }
    onPressed: (e) => root.held = at(e.x)
    onPositionChanged: (e) => root.held = at(e.x)
    onReleased: root.moved(root.held)
  }
}
