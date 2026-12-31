import QtQuick
// An upright level for the frame's edge: a slim track with a round handle. Drag it or scroll on it.
Item {
  id: root
  property real value: 0
  property real to: 1
  property string icon
  signal moved(real value)
  implicitWidth: 32; implicitHeight: 158
  readonly property real part: Math.max(0, Math.min(1, value / to))
  property real shown: part
  Behavior on shown { enabled: !ma.pressed; NumberAnimation { duration: Theme.ms(200); easing.type: Easing.OutCubic } }
  Rectangle { anchors.fill: parent; radius: width / 2; color: Theme.card }
  Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: root.width + (root.height - root.width) * root.shown; radius: width / 2; color: Theme.second }
  Rectangle {
    y: (root.height - root.width) * (1 - root.shown); width: root.width; height: width; radius: width / 2; color: Theme.fg
    Icon { visible: !ma.pressed; anchors.centerIn: parent; name: root.icon; on: true; size: 19; color: Theme.bg }
    Txt { visible: ma.pressed; anchors.centerIn: parent; text: Math.round(root.value * 100); step: -2; weight: Font.Bold; color: Theme.bg }
  }
  MouseArea {
    id: ma
    anchors.fill: parent; preventStealing: true; cursorShape: Qt.PointingHandCursor
    function put(y) { root.moved(Math.max(0, Math.min(1, 1 - (y - root.width / 2) / (root.height - root.width))) * root.to) }
    onPressed: (e) => put(e.y)
    onPositionChanged: (e) => put(e.y)
    onWheel: (e) => root.moved(Math.max(0, Math.min(root.to, root.value + (e.angleDelta.y > 0 ? 1 : -1) * Cfg.o.sound.step / 100)))
  }
}
