import QtQuick
// Marks the item it sits in as something the frame bar has a small panel for. The bar itself looks which one the pointer is
// at (`spotAt`), over its full thickness, so moving between two of them can't close anything.
Item {
  id: root
  required property var bar
  property string to
  property real reach: 4                 // how far beyond the item it counts
  readonly property Item host: parent
  visible: false
  Component.onCompleted: bar.spots.push(root)
  Component.onDestruction: { const i = bar.spots.indexOf(root); if (i >= 0) bar.spots.splice(i, 1) }
}
