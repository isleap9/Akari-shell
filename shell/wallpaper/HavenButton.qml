import QtQuick
import qs.settings.pieces
import qs.ui
// One Wallhaven filter button: Btn in the frame panel, SetTap in Settings.
Item {
  id: root
  property bool settings: false
  property string icon
  property string text
  property bool on: false
  property bool tonal: false
  property bool toggle: false
  property int h: 32
  property int size: 20
  property int pad: 6
  property int pt: 11
  signal clicked()
  implicitWidth: root.settings ? tap.implicitWidth : btn.implicitWidth
  implicitHeight: root.settings ? tap.implicitHeight : btn.implicitHeight
  Btn {
    id: btn
    anchors.centerIn: parent
    visible: !root.settings
    h: root.h; icon: root.icon; text: root.text; on: root.on
    onClicked: root.clicked()
  }
  SetTap {
    id: tap
    anchors.centerIn: parent
    visible: root.settings
    icon: root.icon; text: root.text; on: root.on; toggle: root.toggle
    tone: root.tonal ? "tonal" : "filled"
    pt: root.pt; pad: root.pad; size: root.size
    onClicked: root.clicked()
  }
}
