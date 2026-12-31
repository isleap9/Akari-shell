import QtQuick
import qs.core
import qs.ui

// App volumes card of the game bar. Reuses PipeWire's streams through Sys; pinned cards show a snapshot.
Item {
  id: root
  property bool frozen: false
  property var snap: ({})
  readonly property var rows: frozen ? (snap?.mixer ?? []) : Sys.streams.slice(0, 3)
  function nameOf(m) { return frozen ? (m.label ?? "Audio") : (m.properties?.["application.name"] ?? m.name ?? "Audio") }
  function volOf(m) { return frozen ? (m.volume ?? 0) : (m.audio?.volume ?? 0) }
  function mutedOf(m) { return frozen ? !!m.muted : !!m.audio?.muted }
  function setVol(m, v) { if (frozen || !m.audio) return; m.audio.muted = false; m.audio.volume = Math.max(0, Math.min(1.5, v)) }
  function toggleMute(m) { if (frozen || !m.audio) return; m.audio.muted = !m.audio.muted }
  Txt {
    anchors.centerIn: parent
    visible: root.rows.length === 0
    text: "No apps playing audio"
    step: -1
    color: Theme.dim
  }
  Column {
    anchors { fill: parent; topMargin: 2 }
    spacing: 4
    Repeater {
      model: root.rows
      Item {
        required property var modelData
        width: root.width; height: 42
        GameButton {
          x: 0; y: 7; compact: true
          icon: root.mutedOf(modelData) ? "volume_off" : "volume_up"
          onClicked: root.toggleMute(modelData)
        }
        Txt { x: 36; y: 2; width: 104; text: root.nameOf(modelData); step: -2; weight: Font.DemiBold }
        Txt { x: 36; y: 21; width: 104; text: root.mutedOf(modelData) ? "Muted" : Math.round(root.volOf(modelData) * 100) + "%"; step: -3; color: Theme.dim }
        GameSlider {
          x: 148; y: 7; width: Math.max(0, root.width - 148); height: 28
          value: root.volOf(modelData)
          to: 1.5
          interactive: !root.frozen
          onMoved: (v) => root.setVol(modelData, v)
        }
      }
    }
  }
}
