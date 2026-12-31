import QtQuick
// Marks the item it sits in as something the frame bar has a small panel for. The bar itself looks which one the pointer is
// at (`spotAt`), over its full thickness, so moving between two of them can't close anything.
Item {
  id: root
  required property var bar
  property string to
  property real reach: 4                 // how far beyond the item it counts
  property bool active: true
  readonly property Item host: parent
  visible: false
  function sync() {
    const i = bar.spots.indexOf(root)
    if (active && i < 0) bar.spots.push(root)
    else if (!active && i >= 0) bar.spots.splice(i, 1)
  }
  onActiveChanged: sync()
  Component.onCompleted: sync()
  Component.onDestruction: { const i = bar.spots.indexOf(root); if (i >= 0) bar.spots.splice(i, 1) }
}
