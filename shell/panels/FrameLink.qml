import QtQuick
import QtQuick.Layouts
import qs.core
import qs.ui
// A network or device with a round link button.
RowLayout {
  id: lk
  property string icon
  property string label
  property bool on: false
  property bool busy: false
  property bool lock: false
  property string tail
  signal picked()
  Layout.fillWidth: true; Layout.rightMargin: 4; spacing: 8
  Accessible.role: Accessible.Button
  Accessible.name: lk.label + (lk.tail ? ", " + lk.tail : "")
  Accessible.description: lk.busy ? "Connecting" : lk.on ? "Connected" : "Not connected"
  Accessible.onPressAction: lk.picked()
  Icon { name: lk.icon; size: 20; color: lk.on ? Theme.accent : Theme.dim }
  Icon { visible: lk.lock; name: "lock"; size: 20 }
  Say { Layout.fillWidth: true; Layout.leftMargin: 4; text: lk.label; pt: 14; weight: lk.on ? Font.Medium : Font.Normal; color: lk.on ? Theme.accent : Theme.fg }
  Say { visible: text; text: lk.tail; color: Theme.dim }
  Rectangle {
    implicitWidth: 26; implicitHeight: 26; radius: 13; color: lk.on ? Theme.accent : "transparent"; opacity: lk.busy ? 0.4 : 1
    Ripple { area: lm; ink: lk.on ? Theme.ink : Theme.fg }
    Icon { anchors.centerIn: parent; name: lk.on ? "link_off" : "link"; size: 20; color: lk.on ? Theme.ink : Theme.fg }
    MouseArea { id: lm; anchors.fill: parent; hoverEnabled: true; enabled: !lk.busy; cursorShape: Qt.PointingHandCursor; onClicked: lk.picked() }
  }
}
