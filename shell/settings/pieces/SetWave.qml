import QtQuick
import Quickshell.Widgets
import qs.core
import qs.ui
// Ripple for shapes whose corners differ: the hover tint and press wave of a settings card.
Item {
  id: root
  required property MouseArea area
  property color ink: Theme.fg
  property var shape: parent          // whose corners it follows
  anchors.fill: parent
  Rectangle {
    anchors.fill: parent; color: root.ink
    topLeftRadius: root.shape.topLeftRadius; topRightRadius: root.shape.topRightRadius; bottomLeftRadius: root.shape.bottomLeftRadius; bottomRightRadius: root.shape.bottomRightRadius
    opacity: root.area.containsMouse && root.area.enabled ? 0.08 : 0
    Behavior on opacity { Ease {} }
  }
  Loader {
    id: ld
    property point at
    anchors.fill: parent; active: false
    sourceComponent: ClippingRectangle {
      color: "transparent"
      topLeftRadius: root.shape.topLeftRadius; topRightRadius: root.shape.topRightRadius; bottomLeftRadius: root.shape.bottomLeftRadius; bottomRightRadius: root.shape.bottomRightRadius
      Rectangle {
        id: drop
        readonly property real full: 2.6 * Math.hypot(Math.max(ld.at.x, root.width - ld.at.x), Math.max(ld.at.y, root.height - ld.at.y))
        property real t: 0
        x: ld.at.x - width / 2; y: ld.at.y - height / 2; width: full * t; height: width; radius: width / 2
        color: root.ink; opacity: 0.1
        NumberAnimation on t { from: 0; to: 1; duration: Theme.ms(600); easing.type: Easing.OutCubic }
        SequentialAnimation on opacity {
          running: !root.area.pressed && drop.t > 0.5
          Ease { to: 0; slow: true }
          ScriptAction { script: ld.active = false }
        }
      }
    }
  }
  Connections {
    target: root.area
    function onPressed(e) { if (!Cfg.o.look.ripple || !Cfg.o.motion.speed) return; ld.active = false; ld.at = Qt.point(e.x, e.y); ld.active = true }
  }
}
