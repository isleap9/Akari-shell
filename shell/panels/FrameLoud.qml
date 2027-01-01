import QtQuick
import QtQuick.Layouts
import qs.core
import qs.ui
// The volume of one output, with a button to mute it.
RowLayout {
  id: root
  property var node
  property string label
  property real h: 20
  readonly property var a: node?.audio ?? null
  Layout.fillWidth: true; spacing: 8
  Pad { tone: "text"; size: 20; pad: 6; icon: root.a?.muted ? "volume_off" : "volume_up"; Accessible.name: (root.a?.muted ? "Unmute " : "Mute ") + root.label; onClicked: if (root.a) root.a.muted = !root.a.muted }
  Swell { Layout.fillWidth: true; h: root.h; label: root.label; enabled: !!root.a; opacity: root.a?.muted ? 0.5 : 1; value: (root.a?.volume ?? 0) / Sys.maxVolume; onMoved: (v) => { if (root.a) { root.a.muted = false; root.a.volume = v * Sys.maxVolume } } }
}
