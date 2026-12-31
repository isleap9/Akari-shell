import QtQuick
import qs.core
// The ring around whatever the keyboard is on. It follows the corners of its parent.
Rectangle {
  property var shape: parent
  property bool on: shape.activeFocus
  property real out: 0                // how far outside the shape it sits
  anchors { fill: parent; margins: -out }
  visible: on; z: 5; color: "transparent"; border.width: 2; border.color: Theme.accent
  topLeftRadius: shape.topLeftRadius + out; topRightRadius: shape.topRightRadius + out; bottomLeftRadius: shape.bottomLeftRadius + out; bottomRightRadius: shape.bottomRightRadius + out
}
