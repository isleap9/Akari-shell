import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.core
import qs.services
import qs.settings.pieces
// Settings > Notifications: what each app may do. An app is listed once it has sent something.
ColumnLayout {
  id: root
  spacing: 2
  readonly property var kinds: ({
    "": ["Show", "notifications", ""],
    quiet: ["No popups", "notifications_paused", "Only in the sidebar"],
    always: ["Always show", "notifications_active", "Even with do not disturb, in fullscreen and in games"],
    off: ["Block", "notifications_off", "Nothing of it shows or is kept"]
  })
  SetEmpty { visible: !list.count; first: true; last: true; icon: "notifications"; text: "Apps show up here after their first notification" }
  Repeater {
    id: list
    model: ScriptModel { values: Notifs.apps }
    SetPick {
      required property string modelData
      required property int index
      readonly property var kind: root.kinds[value]
      first: index === 0; last: index === list.count - 1
      icon: kind[1]; title: modelData; hint: kind[2]
      options: Object.keys(root.kinds).map((k) => [k, root.kinds[k][0]]); value: Notifs.mode(modelData)
      onPicked: (v) => Notifs.tune(modelData, v)
    }
  }
}
