import QtQuick
import qs.core
import qs.ui
// What a list shows while there is nothing in it.
SetBox {
  id: root
  property string icon
  property string text
  label: text
  implicitHeight: col.implicitHeight + 56
  Column {
    id: col
    anchors.centerIn: parent; width: parent.width - 40; spacing: 4
    Icon { anchors.horizontalCenter: parent.horizontalCenter; name: root.icon; size: 32; color: Theme.line }
    Say { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: root.text; pt: 16; color: Theme.line; wrapMode: Text.Wrap }
  }
}
