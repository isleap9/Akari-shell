import QtQuick
import qs.core
import qs.ui
// An upright level for the frame's edge: a slim track with a round handle, which shows the number while it changes.
Item {
  id: root
  property real value: 0
  property real to: 1
  property string icon
  property string label
  signal moved(real value)
  implicitWidth: 30; implicitHeight: 150
  Accessible.role: Accessible.Slider
  Accessible.name: root.label || root.icon || "Level"
  Accessible.description: Math.round(root.shown * 100) + "%"
  property real shown: Math.max(0, Math.min(1, value / to))
  Behavior on shown { enabled: !ma.pressed; NumberAnimation { duration: Theme.ms(400); easing.type: Easing.OutCubic } }
  onValueChanged: if (ready) busy.restart()
  property bool ready: false
  Component.onCompleted: ready = true
  Timer { id: busy; interval: 500 }
  readonly property bool telling: ma.pressed || busy.running
  Rectangle { anchors.fill: parent; radius: 15; color: Theme.card }
  Rectangle { anchors.bottom: parent.bottom; width: 30; height: 30 + (root.height - 30) * root.shown; radius: 15; color: Theme.second }
  Rectangle {
    y: (root.height - 30) * (1 - root.shown); width: 30; height: 30; radius: 15; color: Theme.fg
    Icon { anchors.centerIn: parent; name: root.icon; size: 24; color: Theme.bg; opacity: root.telling ? 0 : 1; scale: root.telling ? 0.3 : 1; Behavior on opacity { NumberAnimation { duration: Theme.ms(150) } } Behavior on scale { NumberAnimation { duration: Theme.ms(200) } } }
    Say { anchors.centerIn: parent; text: Math.round(root.value * 100); pt: 11; color: Theme.bg; opacity: root.telling ? 1 : 0; scale: root.telling ? 1 : 0.3; Behavior on opacity { NumberAnimation { duration: Theme.ms(150) } } Behavior on scale { NumberAnimation { duration: Theme.ms(200) } } }
  }
  MouseArea {
    id: ma
    anchors.fill: parent; preventStealing: true; cursorShape: Qt.PointingHandCursor
    function put(y) { root.moved(Math.max(0, Math.min(1, 1 - (y - 15) / (root.height - 30))) * root.to) }
    onPressed: (e) => put(e.y)
    onPositionChanged: (e) => put(e.y)
    onWheel: (e) => root.moved(Math.max(0, Math.min(root.to, root.value + (e.angleDelta.y > 0 ? 1 : -1) * Cfg.o.sound.step / 100)))
  }
}
