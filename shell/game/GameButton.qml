import QtQuick
import qs.core
import qs.ui

// Small solid button for the game bar. No ripples or colour animations: pinned cards must stay still.
Rectangle {
  id: root
  property string icon
  property string text
  property bool on: false
  property bool danger: false
  property bool flat: false
  property bool compact: false
  signal clicked()
  implicitWidth: text ? row.implicitWidth + 22 : size
  implicitHeight: size
  readonly property int size: compact ? 28 : 36
  radius: size / 2
  color: danger ? Theme.badC : on ? Theme.primaryC : flat ? (m.containsMouse ? Theme.high : "transparent") : (m.containsMouse ? Theme.high : Theme.ctl)
  border.width: flat && !danger && !on ? 1 : 0
  border.color: Theme.faint
  opacity: enabled ? 1 : 0.38
  readonly property color ink: danger ? Theme.badInk : on ? Theme.primaryInk : Theme.dim
  Row {
    id: row
    anchors.centerIn: parent
    spacing: 6
    Icon { visible: !!root.icon; name: root.icon; size: Math.round(root.size * 0.52); color: root.ink; on: true }
    Txt { visible: !!root.text; text: root.text; step: -2; weight: Font.DemiBold; color: root.ink }
  }
  MouseArea {
    id: m
    anchors.fill: parent
    hoverEnabled: true
    enabled: root.enabled
    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
    onClicked: root.clicked()
  }
}
