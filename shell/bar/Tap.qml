import QtQuick
import qs.core
import qs.ui
// Lies under a status icon: a click opens the icon's own small panel, and so does pointing at it while `hovers`. It reaches
// over half the gap to the next icon and the bar's full thickness, so a near miss doesn't open the quick settings.
// The circle lights up under the pointer, and stays while the panel this icon opened is there.
Item {
  id: root
  required property var bar
  required property string to
  property bool hovers: false
  property real side: 3                  // how far it goes towards the icons beside it: half the gap
  property real across: 0                // how far it goes beyond the icon, towards the bar's edges
  property color ink: Theme.second
  readonly property bool lit: bar.panel === to && bar.opener === root && to !== "controls"      // for the quick settings the whole pill lights up
  z: -1
  anchors { fill: parent; leftMargin: bar.vertical ? -across : -side; rightMargin: anchors.leftMargin; topMargin: bar.vertical ? -side : -across; bottomMargin: anchors.topMargin }
  Spot { bar: root.bar; to: root.to; reach: 1; active: root.hovers }
  Rectangle {
    anchors.centerIn: parent
    width: (root.bar.vertical ? root.width : root.height) - 10; height: width; radius: width / 2
    color: Theme.tint(root.ink, root.lit ? 0.22 : 0)
    Behavior on color { ColorAnimation { duration: Theme.ms(180) } }
    Ripple { area: ma; ink: root.ink; radius: parent.radius; hover: 0.16 }
  }
  MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.bar.toggle(root.to, root) }
}
