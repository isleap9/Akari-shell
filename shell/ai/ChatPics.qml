import QtQuick
import Quickshell.Widgets
import qs.core
import qs.ui
// Small pictures in the chat. With `edits`, a click takes one away.
Row {
  id: root
  property var pics: []
  property bool edits: false
  signal removed(int index)
  spacing: 8
  Repeater {
    model: root.pics
    ClippingRectangle {
      id: pic
      required property string modelData
      required property int index
      width: 56; height: 56; radius: 14; color: Theme.high
      Image { anchors.fill: parent; source: "file://" + encodeURI(pic.modelData).replace(/#/g, "%23").replace(/\?/g, "%3F"); sourceSize.width: 160; fillMode: Image.PreserveAspectCrop; asynchronous: true }
      Rectangle { visible: root.edits && h.hovered; anchors.fill: parent; color: Theme.tint(Theme.bg, 0.6); Icon { anchors.centerIn: parent; name: "close"; size: 24 } }
      HoverHandler { id: h; enabled: root.edits; cursorShape: Qt.PointingHandCursor }
      TapHandler { enabled: root.edits; onTapped: root.removed(pic.index) }
    }
  }
}
