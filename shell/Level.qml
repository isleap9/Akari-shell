import QtQuick
// An upright level for the frame's edge: drag it or scroll on it.
Item {
  id: root
  property real value: 0
  property real to: 1
  property string icon
  signal moved(real value)
  implicitWidth: 44; implicitHeight: 176
  readonly property real part: Math.max(0, Math.min(1, value / to))
  property real shown: part
  Behavior on shown { enabled: !ma.pressed; NumberAnimation { duration: Theme.ms(160); easing.type: Easing.OutCubic } }
  Rectangle { anchors.fill: parent; radius: width / 2; color: Theme.secondC }
  Rectangle {
    readonly property real s: root.width
    anchors.bottom: parent.bottom
    width: s; height: s + (root.height - s) * root.shown; radius: s / 2; color: Theme.accent
    Icon { visible: !ma.pressed; anchors.horizontalCenter: parent.horizontalCenter; y: (parent.s - size) / 2; name: root.icon; on: true; size: 22; color: Theme.ink }
    Txt { visible: ma.pressed; anchors.horizontalCenter: parent.horizontalCenter; y: (parent.s - height) / 2; text: Math.round(root.value * 100); step: -1; weight: Font.Bold; color: Theme.ink }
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
