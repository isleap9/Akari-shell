import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications

// One notification. Used by the popups and the quick settings list.
Rectangle {
  id: root
  required property var n
  property bool popup: false
  signal closed()
  readonly property bool critical: n?.urgency === NotificationUrgency.Critical
  readonly property string pic: !n ? "" : n.image || (n.appIcon ? Quickshell.iconPath(n.appIcon, true) : "")
  implicitHeight: col.implicitHeight + 28
  radius: Theme.inner; color: popup ? Theme.bg : Theme.card
  border.width: critical ? 2 : 0; border.color: Theme.bad
  RowLayout {
    id: col
    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
    spacing: 14
    ClippingRectangle {
      Layout.alignment: Qt.AlignTop
      implicitWidth: 44; implicitHeight: 44; radius: 14; color: Theme.ctl
      Image { visible: root.pic; source: root.pic; anchors.fill: parent; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(88, 88); asynchronous: true }
      Icon { visible: !root.pic; anchors.centerIn: parent; name: root.critical ? "priority_high" : "notifications"; color: Theme.accent }
    }
    ColumnLayout {
      Layout.fillWidth: true
      spacing: 3
      Txt { Layout.fillWidth: true; text: root.n?.summary || root.n?.appName || ""; font.weight: Font.DemiBold }
      Txt { Layout.fillWidth: true; visible: text; text: (root.n?.body || "").replace(/<[^>]+>/g, ""); step: -1; color: Theme.dim; wrapMode: Text.Wrap; maximumLineCount: 4 }
      Flow {
        Layout.fillWidth: true; Layout.topMargin: 6; spacing: 6
        visible: (root.n?.actions.length ?? 0) > 0
        Repeater { model: root.n?.actions ?? []; Btn { required property var modelData; h: 34; text: modelData.text; onClicked: modelData.invoke() } }
      }
    }
    Btn { Layout.alignment: Qt.AlignTop; h: 30; flat: true; icon: "close"; onClicked: { root.closed(); root.n?.dismiss() } }
  }
}
