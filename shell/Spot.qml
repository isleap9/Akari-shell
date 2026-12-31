import QtQuick
// Shows a small panel while the pointer is on the icon it sits in, on the frame bar.
HoverHandler {
  required property var bar
  property string to
  margin: 5
  onHoveredChanged: hovered ? bar.point(to, parent) : bar.unpoint()
}
