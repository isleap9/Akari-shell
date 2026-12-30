import QtQuick
import Quickshell
import Quickshell.Widgets
// An app's icon, or a plain symbol when the icon theme doesn't have it.
Item {
  id: root
  property string icon
  property int size: 32
  readonly property string src: icon ? Quickshell.iconPath(icon, true) : ""
  implicitWidth: size; implicitHeight: size
  IconImage { visible: root.src; implicitSize: root.size; source: root.src }
  Icon { visible: !root.src; anchors.centerIn: parent; name: "deployed_code"; size: Math.round(root.size * 0.8); color: Theme.dim }
}
