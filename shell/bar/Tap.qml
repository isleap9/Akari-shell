import QtQuick
// Lies over a status icon: a click opens the icon's own small panel, and so does pointing at it while `hovers`. It reaches
// over half the gap to the next icon and the bar's full thickness, so a near miss doesn't open the quick settings.
Item {
  id: root
  required property var bar
  required property string to
  property bool hovers: false
  property real across: 0                // how far it goes beyond the icon, towards the bar's edges
  anchors { fill: parent; leftMargin: bar.vertical ? -across : -3; rightMargin: anchors.leftMargin; topMargin: bar.vertical ? -3 : -across; bottomMargin: anchors.topMargin }
  Spot { bar: root.bar; to: root.to; reach: 1; active: root.hovers }
  MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.bar.toggle(root.to, root) }
}
