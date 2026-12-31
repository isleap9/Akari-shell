import QtQuick
import qs.core
// Material slider: a thick track cut by a tall handle. Give it an icon and a bigger `h` for volume-style sliders.
Item {
  id: root
  property real value: 0
  property real from: 0
  property real to: 1
  property real step: 0
  property string icon
  property int h: 16                                   // track height
  readonly property real pos: Math.min(1, Math.max(0, ((drag.active ? held : value) - from) / (to - from)))
  property real held: value
  signal moved(real value)
  readonly property real pad: h > 30 ? h * 0.42 : 6    // so the filled part never vanishes under the icon
  readonly property real mid: pad + (width - pad - 6) * shownPos
  property real shownPos: pos
  readonly property real cut: drag.active ? 5 : 7      // gap on each side of the handle
  readonly property real round: h > 30 ? h * 0.34 : h / 2
  implicitHeight: h > 30 ? h + 8 : 36; implicitWidth: 220
  activeFocusOnTab: true
  Accessible.role: Accessible.Slider
  Behavior on shownPos { enabled: !drag.active; NumberAnimation { duration: Theme.ms(200); easing.type: Easing.OutCubic } }
  function put(x) {
    let v = from + Math.min(1, Math.max(0, (x - pad) / (width - pad - 6))) * (to - from)
    if (step) v = Math.round(v / step) * step
    held = Math.min(to, Math.max(from, Number(v.toFixed(4))))
    moved(held)
  }
  function nudge(n) { held = value; const s = step || (to - from) / 20; moved(Math.min(to, Math.max(from, Number((value + n * s).toFixed(4))))) }
  Keys.onLeftPressed: nudge(-1)
  Keys.onRightPressed: nudge(1)
  Rectangle {
    id: full
    anchors.verticalCenter: parent.verticalCenter
    width: Math.max(0, root.mid - root.cut); height: root.h; color: Theme.accent
    topLeftRadius: root.round; bottomLeftRadius: root.round; topRightRadius: 3; bottomRightRadius: 3
  }
  Rectangle {
    anchors.verticalCenter: parent.verticalCenter
    x: root.mid + root.cut; width: Math.max(0, root.width - x); height: root.h; color: Theme.secondC
    topRightRadius: root.round; bottomRightRadius: root.round; topLeftRadius: 3; bottomLeftRadius: 3
    Rectangle { visible: parent.width > 14; width: 4; height: 4; radius: 2; color: Theme.secondInk; anchors { right: parent.right; rightMargin: root.h > 30 ? 10 : 6; verticalCenter: parent.verticalCenter } }
  }
  Rectangle {
    anchors.verticalCenter: parent.verticalCenter
    x: root.mid - width / 2; width: drag.active || root.activeFocus ? 2 : 4; height: root.h > 30 ? root.h + 8 : 34; radius: 2; color: Theme.accent
    Behavior on width { NumberAnimation { duration: Theme.ms(120) } }
  }
  Icon {
    visible: root.icon; name: root.icon; on: true; size: 22; anchors.verticalCenter: parent.verticalCenter
    readonly property bool inside: full.width > size + 18
    color: inside ? Theme.ink : Theme.secondInk
    x: inside ? 12 : root.mid + root.cut + 10
  }
  MouseArea {
    id: drag
    property bool active: pressed
    anchors.fill: parent
    cursorShape: Qt.PointingHandCursor; preventStealing: true
    onPressed: (e) => root.put(e.x)
    onPositionChanged: (e) => root.put(e.x)
    onWheel: (e) => root.nudge(e.angleDelta.y > 0 ? 1 : -1)
  }
}
