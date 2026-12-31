import QtQuick
import qs.core
import qs.ui

// A draggable card of the game bar. Header drags it, the pin button keeps it on screen when the bar is closed.
Rectangle {
  id: root
  property string cardId
  property string title
  property string icon
  property bool pinned: false
  property bool editable: true
  property real normX: 0
  property real normY: 0
  property bool dragging: false
  readonly property real pad: 12
  readonly property real maxX: Math.max(pad, (parent ? parent.width : width + pad * 2) - width - pad)
  readonly property real maxY: Math.max(pad, (parent ? parent.height : height + pad * 2) - height - pad)
  default property alias content: body.data
  signal pinToggled()
  signal moved(real nx, real ny)
  signal dragOn(bool on)
  width: 320; height: 240
  radius: Math.min(24, Math.max(12, Theme.radius))
  color: Theme.low
  border.width: 1
  border.color: dragging ? Theme.accent : Theme.faint
  z: dragging ? 10 : 1
  function restore() {
    x = pad + Math.max(0, Math.min(1, normX)) * Math.max(0, maxX - pad)
    y = pad + Math.max(0, Math.min(1, normY)) * Math.max(0, maxY - pad)
  }
  function nxNow() { const s = maxX - pad; return s > 0 ? Math.max(0, Math.min(1, (x - pad) / s)) : 0 }
  function nyNow() { const s = maxY - pad; return s > 0 ? Math.max(0, Math.min(1, (y - pad) / s)) : 0 }
  function finishDrag() {
    if (!dragging) return
    dragging = false
    dragOn(false)
    moved(nxNow(), nyNow())
  }
  onNormXChanged: if (!dragging) restore()
  onNormYChanged: if (!dragging) restore()
  onVisibleChanged: if (visible && !dragging) restore()
  Component.onCompleted: restore()
  Connections {
    target: root.parent
    function onWidthChanged() { if (!root.dragging) root.restore() }
    function onHeightChanged() { if (!root.dragging) root.restore() }
  }
  Rectangle {
    id: chip
    x: 12; y: 8; width: 30; height: 30; radius: 15; color: Theme.primaryC
    Icon { anchors.centerIn: parent; name: root.icon; size: 17; color: Theme.primaryInk; on: true }
  }
  Txt { x: 50; y: 8; width: Math.max(0, pin.x - 58); height: 30; text: root.title; weight: Font.DemiBold; verticalAlignment: Text.AlignVCenter }
  Rectangle {
    id: pin
    x: root.width - 42; y: 8; width: 30; height: 30; radius: 15
    color: root.pinned ? Theme.primaryC : Theme.ctl
    Icon { anchors.centerIn: parent; name: "keep"; size: 16; color: root.pinned ? Theme.primaryInk : Theme.dim; on: true }
    MouseArea { anchors.fill: parent; enabled: root.editable; cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor; onClicked: root.pinToggled() }
  }
  MouseArea {
    id: drag
    x: 0; y: 0; width: pin.x; height: 44
    enabled: root.editable
    preventStealing: true
    cursorShape: enabled ? Qt.SizeAllCursor : Qt.ArrowCursor
    drag.target: root
    drag.axis: Drag.XAndYAxis
    drag.threshold: 0
    drag.minimumX: root.pad; drag.maximumX: root.maxX
    drag.minimumY: root.pad; drag.maximumY: root.maxY
    onPressed: { root.dragging = true; root.dragOn(true) }
    onReleased: root.finishDrag()
    onCanceled: root.finishDrag()
  }
  Rectangle { x: 12; y: 44; width: parent.width - 24; height: 1; color: Theme.faint }
  Item {
    id: body
    x: 12; y: 50; width: parent.width - 24; height: parent.height - 60
  }
}
