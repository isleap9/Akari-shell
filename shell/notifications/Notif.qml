import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications
import qs.core
import qs.services
import qs.ui

// One notification. Used by the popups and the quick settings list.
Rectangle {
  id: root
  required property var n
  property bool popup: false
  signal closed()
  readonly property bool critical: n?.urgency === NotificationUrgency.Critical
  readonly property string pic: !n ? "" : n.image || (n.appIcon ? Quickshell.iconPath(n.appIcon, true) : "")
  implicitHeight: col.implicitHeight + 28
  radius: popup ? 24 : 5; color: critical ? Theme.badC : popup ? Theme.tint(Theme.card, Theme.opacity) : Theme.card
  readonly property color ink: critical ? Theme.badInk : Theme.fg
  RowLayout {
    id: col
    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
    spacing: 14
    ClippingRectangle {
      Layout.alignment: Qt.AlignTop
      implicitWidth: 44; implicitHeight: 44; radius: root.pic ? 16 : 0; color: "transparent"
      MShape { visible: !root.pic; anchors.fill: parent; color: root.critical ? Theme.bad : Theme.primaryC }
      Image { visible: root.pic; source: root.pic; anchors.fill: parent; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(88, 88); asynchronous: true }
      Icon { visible: !root.pic; anchors.centerIn: parent; name: root.critical ? "priority_high" : "notifications"; color: root.critical ? Theme.badC : Theme.primaryInk; on: true }
    }
    ColumnLayout {
      Layout.fillWidth: true
      spacing: 3
      Txt { Layout.fillWidth: true; text: root.n?.summary || root.n?.appName || ""; weight: Font.DemiBold; color: root.ink }
      Txt { Layout.fillWidth: true; visible: text; text: Notifs.plain(root.n?.body); step: -1; color: root.critical ? root.ink : Theme.dim; wrapMode: Text.Wrap; maximumLineCount: 4 }
      Flow {
        Layout.fillWidth: true; Layout.topMargin: 6; spacing: 6
        readonly property string code: Notifs.code(root.n)
        visible: (root.n?.actions.length ?? 0) > 0 || !!code
        Btn { visible: !!parent.code; h: 34; icon: done.running ? "check" : "content_copy"; text: done.running ? "Copied" : "Copy " + parent.code; onClicked: { Notifs.copyCode(parent.code); done.restart() } Timer { id: done; interval: 2000 } }
        Repeater { model: root.n?.actions ?? []; Btn { required property var modelData; h: 34; text: modelData.text; onClicked: modelData.invoke() } }
      }
    }
    Btn { Layout.alignment: Qt.AlignTop; h: 30; flat: true; icon: "close"; ink: root.critical ? root.ink : Theme.dim; onClicked: { root.closed(); root.n?.dismiss() } }
  }
}
