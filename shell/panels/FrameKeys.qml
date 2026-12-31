import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Notifications
import qs.core
import qs.ui
// The buttons under an unfolded notification: dismiss, its own actions, copy.
RowLayout {
  id: ks
  property var n
  signal dropped()
  readonly property bool hot: n?.urgency === NotificationUrgency.Critical
  readonly property color fill: hot ? Theme.second : Theme.ctl
  readonly property color ink: hot ? Theme.bg : Theme.dim
  readonly property bool bare: !(n?.actions.length > 0)
  spacing: 4
  Pad { Layout.fillWidth: ks.bare; icon: "close"; pad: 4; fill: ks.fill; ink: ks.ink; onClicked: { ks.dropped(); ks.n?.dismiss() } }
  Repeater { model: ks.n?.actions ?? []; Pad { required property var modelData; Layout.fillWidth: true; Layout.minimumWidth: 40; clip: true; text: modelData.text; pad: 6; fill: ks.fill; ink: ks.ink; onClicked: modelData.invoke() } }
  Pad { id: cp; Layout.fillWidth: ks.bare; icon: ct.running ? "inventory" : "content_copy"; pad: 4; fill: ks.fill; ink: ks.ink; onClicked: { Quickshell.clipboardText = (ks.n?.body || "").replace(/<[^>]+>/g, ""); ct.restart() } Timer { id: ct; interval: 3000 } }
}
