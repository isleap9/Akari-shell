import QtQuick
import QtQuick.Layouts
// One row: name and hint on the left, whatever you put inside on the right.
Rectangle {
  id: root
  property string title
  property string hint
  property string icon
  default property alias extra: slot.data
  Layout.fillWidth: true
  implicitHeight: Math.max(64, lay.implicitHeight + 20)
  color: Theme.card
  radius: 5
  RowLayout {
    id: lay
    anchors { left: parent.left; right: parent.right; leftMargin: 20; rightMargin: 16; verticalCenter: parent.verticalCenter }
    spacing: 16
    Icon { visible: root.icon; name: root.icon; color: Theme.dim }
    ColumnLayout {
      Layout.fillWidth: true
      spacing: 2
      Txt { Layout.fillWidth: true; text: root.title; weight: Font.Medium }
      Txt { Layout.fillWidth: true; visible: text; text: root.hint; step: -2; color: Theme.dim; wrapMode: Text.Wrap }
    }
    RowLayout { id: slot; spacing: 10 }
  }
}
