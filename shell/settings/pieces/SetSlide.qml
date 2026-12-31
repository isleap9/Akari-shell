import QtQuick
import QtQuick.Layouts
import qs.core
import qs.ui
// A row with its name and value above a slider. Arrow keys and the wheel move it one step.
SetBox {
  id: root
  property string icon
  property string title
  property string hint
  property real value: 0
  property real from: 0
  property real to: 1
  property real step: 0
  property string shown: Math.round(value * 100) + "%"
  default property alias extra: slot.data
  signal moved(real value)
  function snap(v) { if (step) v = from + Math.round((v - from) / step) * step; return Math.min(to, Math.max(from, Number(v.toFixed(4)))) }
  function put(v) { v = snap(v); if (v !== value) moved(v) }
  function nudge(n) { put(value + n * (step || (to - from) / 20)) }
  label: title + ", " + shown
  implicitHeight: lay.implicitHeight + 36
  activeFocusOnTab: enabled
  Accessible.role: Accessible.Slider; Accessible.onIncreaseAction: nudge(1); Accessible.onDecreaseAction: nudge(-1)
  Keys.onLeftPressed: nudge(-1)
  Keys.onRightPressed: nudge(1)
  RowLayout {
    id: lay
    anchors { fill: parent; margins: 20; topMargin: 16 }
    spacing: 12; opacity: root.enabled ? 1 : 0.5
    Icon { visible: root.icon; name: root.icon; size: 24; color: Theme.dim }
    ColumnLayout {
      Layout.fillWidth: true; spacing: 12
      RowLayout {
        Layout.fillWidth: true; spacing: 8
        ColumnLayout {
          Layout.fillWidth: true; spacing: 0
          Say { Layout.fillWidth: true; text: root.title }
          Say { Layout.fillWidth: true; visible: text; text: root.hint; pt: 11; color: Theme.line; wrapMode: Text.Wrap; maximumLineCount: 3 }
        }
        RowLayout { id: slot; spacing: 8 }
        Undo { row: root; Layout.alignment: Qt.AlignTop; Layout.topMargin: -5; Layout.bottomMargin: -5 }
        Say { Layout.alignment: Qt.AlignTop; text: root.shown; color: Theme.line }
      }
      Item {
        Layout.fillWidth: true; implicitHeight: 24
        Swell { anchors.fill: parent; h: 24; round: 8; label: root.title; value: (root.value - root.from) / (root.to - root.from); onMoved: (v) => { root.quiet = true; root.forceActiveFocus(); root.put(root.from + v * (root.to - root.from)) } }
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.NoButton; onWheel: (e) => root.nudge(e.angleDelta.y > 0 ? 1 : -1) }
      }
    }
  }
}
