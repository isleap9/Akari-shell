import QtQuick
import QtQuick.Layouts
import qs.core
import qs.ui
// A settings row: icon, name and hint on the left, whatever you put inside on the right.
SetBox {
  id: root
  property string icon
  property string app                  // the icon of an app, in its place
  property bool fill: true             // of the icon
  property color tint: Theme.dim       // of the icon
  property string title
  property string hint
  property bool bad: false             // the hint is an error
  property real pt: 12
  property real air: 24                // above and below together
  default property alias extra: slot.data
  label: title + (hint ? ". " + hint : "")
  implicitHeight: Math.max(48, lay.implicitHeight + air)
  RowLayout {
    id: lay
    anchors { left: parent.left; right: parent.right; leftMargin: 20; rightMargin: 20; verticalCenter: parent.verticalCenter }
    spacing: 12
    opacity: root.enabled ? 1 : 0.5
    Behavior on opacity { Ease {} }
    AppIcon { visible: root.app; icon: root.app; size: 32 }
    Icon { visible: root.icon && !root.app; name: root.icon; on: root.fill; size: 24; color: root.tint }
    ColumnLayout {
      Layout.fillWidth: true; Layout.minimumWidth: 90
      spacing: 0
      Say { Layout.fillWidth: true; text: root.title; pt: root.pt }
      Say { Layout.fillWidth: true; visible: text; text: root.hint; pt: 11; color: root.bad ? Theme.bad : Theme.line; wrapMode: Text.Wrap; maximumLineCount: 3 }
    }
    RowLayout { id: slot; spacing: 8 }
  }
}
