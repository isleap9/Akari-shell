import QtQuick
import qs.core
import qs.ui
// A scrolling page whose top and bottom fade out when there is more in that direction.
Flickable {
  id: root
  property real over: contentY > -topMargin + 1 ? 0 : 1
  property real under: contentY + height < contentHeight + bottomMargin - 1 ? 0 : 1
  Behavior on over { Ease { slow: true } }
  Behavior on under { Ease { slow: true } }
  flickableDirection: Flickable.VerticalFlick; boundsBehavior: Flickable.StopAtBounds; clip: true
  layer.enabled: over < 1 || under < 1
  layer.effect: ShaderEffect { property real head: root.over; property real foot: root.under; fragmentShader: Qt.resolvedUrl("../../shaders/fade.frag.qsb") }
  NumberAnimation { id: glide; target: root; property: "contentY"; duration: Theme.ms(300); easing.type: Easing.OutCubic }
  function bound(y) { return Math.max(-topMargin, Math.min(y, Math.max(-topMargin, contentHeight + bottomMargin - height))) }
  // Brings an item into view: a fifth from the top, or only as far as needed.
  function reveal(item, far) {
    const at = item.mapToItem(contentItem, 0, 0).y, edge = height * 0.2
    if (far) { glide.stop(); contentY = bound(at - edge); return }
    const y = at < contentY + edge ? at - edge : at + item.height > contentY + height - edge ? at + item.height - height + edge : contentY
    if (y !== contentY) { glide.stop(); glide.to = bound(y); glide.start() }
  }
  // Keeps whatever the keyboard is on in view.
  readonly property Item at: Window.activeFocusItem
  onAtChanged: { if (moving || pressed_) return; for (let i = at; i; i = i.parent) if (i === contentItem) { reveal(at, false); return } }
  property bool pressed_: false
  TapHandler { onPressedChanged: root.pressed_ = pressed; onTapped: root.forceActiveFocus() }
}
