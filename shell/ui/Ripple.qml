import QtQuick
import Quickshell.Widgets
import qs.core

// Hover tint and the Material ripple. Put it inside a rounded item: Ripple { area: someMouseArea }
Item {
  id: root
  required property MouseArea area
  property color ink: Theme.fg
  property real radius: parent.radius ?? 0
  property real hover: 0.08
  anchors.fill: parent
  Rectangle {
    anchors.fill: parent; radius: root.radius; color: root.ink
    opacity: root.area.containsMouse && root.area.enabled ? root.hover : 0
    Behavior on opacity { NumberAnimation { duration: Theme.ms(150) } }
  }
  Loader {
    id: ld
    property point at
    anchors.fill: parent
    active: false      // the clip only exists while a ripple is spreading
    sourceComponent: ClippingRectangle {
      radius: root.radius; color: "transparent"
      Rectangle {
        id: drop
        readonly property real full: 2 * Math.hypot(Math.max(ld.at.x, root.width - ld.at.x), Math.max(ld.at.y, root.height - ld.at.y))
        property real t: 0
        x: ld.at.x - width / 2; y: ld.at.y - height / 2
        width: full * (0.15 + 0.85 * t); height: width; radius: width / 2
        color: root.ink; opacity: 0.14
        NumberAnimation on t { from: 0; to: 1; duration: Theme.ms(420); easing.type: Easing.OutCubic }
        SequentialAnimation on opacity {
          running: !root.area.pressed && drop.t > 0.35
          NumberAnimation { to: 0; duration: Theme.ms(280) }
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
