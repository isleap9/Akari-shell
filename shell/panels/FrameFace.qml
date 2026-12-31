import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications
import qs.core
import qs.ui
// The round picture of a notification: its image, its app, or a symbol.
Item {
  id: face
  property var n
  readonly property bool hot: n?.urgency === NotificationUrgency.Critical
  readonly property bool low: n?.urgency === NotificationUrgency.Low
  readonly property color fill: hot ? Theme.accent : low ? Theme.ctl : Theme.second
  readonly property string app: n?.appIcon ? Quickshell.iconPath(n.appIcon, true) : ""
  implicitWidth: 42; implicitHeight: 42
  Form { anchors.fill: parent; color: face.fill; kind: face.hot && !face.n?.image && !face.app ? "softburst" : "circle" }
  Icon { visible: !face.n?.image && !face.app; anchors.centerIn: parent; name: face.hot ? "release_alert" : "chat"; size: 24; color: face.hot ? Theme.ink : face.low ? Theme.dim : Theme.bg }
  Image { visible: !face.n?.image && !!face.app; anchors.centerIn: parent; width: 25; height: 25; source: face.app; sourceSize: Qt.size(50, 50); asynchronous: true }
  ClippingRectangle { visible: !!face.n?.image; anchors.fill: parent; radius: 21; color: "transparent"; Image { anchors.fill: parent; source: face.n?.image ?? ""; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(84, 84); asynchronous: true } }
  Rectangle { visible: !!face.n?.image && !!face.app; anchors { right: parent.right; bottom: parent.bottom } width: 20; height: 20; radius: 10; color: face.fill; Image { anchors.centerIn: parent; width: 12; height: 12; source: face.app; sourceSize: Qt.size(24, 24) } }
}
