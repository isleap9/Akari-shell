import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.core
import qs.settings.pieces
import qs.ui
// Settings > Audio > App volumes.
ColumnLayout {
  spacing: 2
  Say { Layout.fillWidth: true; Layout.leftMargin: 8; Layout.bottomMargin: 10; text: "Adjust each app that is playing something."; color: Theme.line; wrapMode: Text.Wrap }
  SetEmpty { visible: !list.count; first: true; last: true; icon: "music_off"; text: "No apps playing audio" }
  Repeater {
    id: list
    model: ScriptModel { values: Sys.streams }
    SetSlide {
      required property var modelData
      required property int index
      readonly property var a: modelData.audio
      first: index === 0; last: index === list.count - 1
      icon: a?.muted ? "volume_off" : "volume_up"; title: modelData.properties["application.name"] ?? modelData.name; hint: modelData.properties["media.name"] ?? ""
      step: 0.01; value: a?.volume ?? 0; onMoved: (v) => { if (a) a.volume = v }
    }
  }
}
