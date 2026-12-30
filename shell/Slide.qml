import QtQuick
// Slider. Fat ones (h > 30) hold an icon inside the track.
Item {
  id: root
  property real value: 0
  property real from: 0
  property real to: 1
  property real step: 0
  property string icon
  property int h: 20
  readonly property real pos: Math.min(1, Math.max(0, ((drag.active ? held : value) - from) / (to - from)))
  property real held: value
  signal moved(real value)
  implicitHeight: h; implicitWidth: 220
  activeFocusOnTab: true
  Accessible.role: Accessible.Slider
  function put(x) {
    const pad = h > 30 ? 0 : h / 2
    let v = from + Math.min(1, Math.max(0, (x - pad) / (width - pad * 2))) * (to - from)
    if (step) v = Math.round(v / step) * step
    held = Math.min(to, Math.max(from, Number(v.toFixed(4))))
    moved(held)
  }
  function nudge(n) { held = value; const s = step || (to - from) / 20; moved(Math.min(to, Math.max(from, Number((value + n * s).toFixed(4))))) }
  Keys.onLeftPressed: nudge(-1)
  Keys.onRightPressed: nudge(1)
  Rectangle {
    anchors.verticalCenter: parent.verticalCenter
    width: parent.width; height: root.h > 30 ? root.h : 6; radius: height / 2
    color: Theme.ctl; clip: root.h > 30
    border.width: root.activeFocus && root.h > 30 ? 2 : 0; border.color: Theme.fg
    Rectangle {
      width: root.h > 30 ? Math.max(root.h, root.width * root.pos) : knob.x + knob.width / 2
      height: parent.height; radius: height / 2; color: Theme.accent
      Behavior on width { enabled: !drag.active; NumberAnimation { duration: Theme.ms(160); easing.type: Easing.OutCubic } }
    }
    Icon { visible: root.icon; name: root.icon; on: true; size: 22; color: Theme.ink; anchors.verticalCenter: parent.verticalCenter; x: (root.h - size) / 2 }
  }
  Rectangle {
    id: knob
    visible: root.h <= 30
    width: root.h; height: root.h; radius: root.h / 2; color: Theme.accent
    x: (root.width - width) * root.pos
    scale: drag.active ? 1.2 : 1
    border.width: root.activeFocus ? 2 : 0; border.color: Theme.fg
    Behavior on scale { Move { base: 200 } }
    Behavior on x { enabled: !drag.active; NumberAnimation { duration: Theme.ms(160); easing.type: Easing.OutCubic } }
  }
  MouseArea {
    id: drag
    property bool active: pressed
    anchors.fill: parent; anchors.margins: root.h > 30 ? 0 : -6
    cursorShape: Qt.PointingHandCursor; preventStealing: true
    onPressed: (e) => root.put(e.x + x)
    onPositionChanged: (e) => root.put(e.x + x)
    onWheel: (e) => root.nudge(e.angleDelta.y > 0 ? 1 : -1)
  }
}
