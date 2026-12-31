import QtQuick
import QtQuick.Layouts
import qs.core
import qs.settings.pieces
// Settings > Audio: volume, microphone and which devices to use.
ColumnLayout {
  id: root
  spacing: 2
  readonly property var mic: Sys.mic?.audio ?? null
  function sorted(l) { return l.slice().sort((a, b) => Sys.nodeName(a).localeCompare(Sys.nodeName(b))) }
  SetSlide { first: true; icon: Sys.volumeIcon; title: "Output"; to: Sys.maxVolume; step: 0.01; value: Sys.volume; enabled: !!Sys.sink; shown: Math.round(Sys.volume * 100) + "%"; onMoved: (v) => Sys.setVolume(v) }
  SetFlip { title: "Muted"; enabled: !!Sys.sink; on: Sys.muted; onToggled: Sys.mute() }
  SetEmpty { visible: !Sys.sinks.length; last: true; icon: "speaker"; text: "No output devices" }
  Repeater { model: root.sorted(Sys.sinks); SetDevice { required property var modelData; required property int index; last: index === Sys.sinks.length - 1; icon: "speaker"; name: Sys.nodeName(modelData); on: modelData.id === Sys.sink?.id; onClicked: Sys.useSink(modelData) } }
  SetSlide { Layout.topMargin: 14; first: true; icon: root.mic?.muted ? "mic_off" : "mic"; title: "Input"; step: 0.01; value: root.mic?.volume ?? 0; enabled: !!root.mic; onMoved: (v) => { if (root.mic) root.mic.volume = v } }
  SetFlip { title: "Muted"; label: "Input muted"; enabled: !!root.mic; on: root.mic?.muted ?? false; onToggled: root.mic.muted = !root.mic.muted }
  SetEmpty { visible: !Sys.sources.length; last: true; icon: "mic_off"; text: "No input devices" }
  Repeater { model: root.sorted(Sys.sources); SetDevice { required property var modelData; required property int index; last: index === Sys.sources.length - 1; icon: "mic"; name: Sys.nodeName(modelData); on: modelData.id === Sys.mic?.id; onClicked: Sys.useSource(modelData) } }
}
