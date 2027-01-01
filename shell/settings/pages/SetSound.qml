import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.core
import qs.services
import qs.settings.pieces
// Settings > Audio: volume, microphone and which devices to use.
ColumnLayout {
  id: root
  spacing: 2
  readonly property var mic: Sys.mic?.audio ?? null
  function sorted(l) { return l.slice().sort((a, b) => Sys.nodeName(a).localeCompare(Sys.nodeName(b))) }
  SetSlide { first: true; icon: Sys.volumeIcon; title: Together.active ? "All together" : "Output"; to: Sys.maxVolume; step: 0.01; value: Sys.volume; enabled: !!Sys.sink; shown: Math.round(Sys.volume * 100) + "%"; onMoved: (v) => Sys.setVolume(v) }
  SetFlip { title: "Muted"; enabled: !!Sys.sink; on: Sys.muted; onToggled: Sys.mute() }
  SetEmpty { visible: !Sys.sinks.length; last: true; icon: "speaker"; text: "No output devices" }
  SetFlip { visible: Together.choices.length > 1 || Together.on; title: "Several outputs at once"; hint: Together.on && Together.outs.length < 2 ? "Tick another output to play through both" : "Speakers and a headset, for example. The volume above turns them all up or down"; on: Together.on; onToggled: Together.toggle() }
  Repeater {
    id: list
    model: ScriptModel { values: root.sorted(Together.on ? Together.choices : Sys.sinks) }
    ColumnLayout {
      id: out
      required property var modelData
      required property int index
      readonly property var a: modelData.audio
      readonly property bool on: Together.on ? Together.has(modelData) : modelData.id === Sys.sink?.id
      readonly property bool loud: Together.active && on
      readonly property bool last: index === list.count - 1 && !(Together.on && Together.away.length)
      spacing: 2
      SetDevice { last: out.last && !out.loud; icon: "speaker"; name: Sys.nodeName(out.modelData); many: Together.on; on: out.on; onClicked: Together.on ? Together.tick(out.modelData) : Sys.useSink(out.modelData) }
      SetSlide {
        visible: out.loud; last: out.last; title: "Its own volume"; label: Sys.nodeName(out.modelData) + ", " + shown; to: Sys.maxVolume; step: 0.01; value: out.a?.volume ?? 0; onMoved: (v) => { if (out.a) { out.a.muted = false; out.a.volume = v } }
        shown: out.a?.muted ? "Muted" : Math.round(value * 100) + "%"
        SetTap { icon: out.a?.muted ? "volume_off" : "volume_up"; label: (out.a?.muted ? "Unmute " : "Mute ") + Sys.nodeName(out.modelData); tone: "text"; pad: 2; size: 20; onClicked: out.a.muted = !out.a.muted }
      }
    }
  }
  Repeater { model: Together.on ? Together.away : []; SetDevice { required property var modelData; required property int index; last: index === Together.away.length - 1; icon: "speaker"; name: modelData.l + ", not connected"; many: true; on: true; onClicked: Together.drop(modelData.n) } }
  SetSlide { Layout.topMargin: 14; first: true; icon: root.mic?.muted ? "mic_off" : "mic"; title: "Input"; step: 0.01; value: root.mic?.volume ?? 0; enabled: !!root.mic; onMoved: (v) => { if (root.mic) root.mic.volume = v } }
  SetFlip { title: "Muted"; label: "Input muted"; enabled: !!root.mic; on: root.mic?.muted ?? false; onToggled: root.mic.muted = !root.mic.muted }
  SetEmpty { visible: !Sys.sources.length; last: true; icon: "mic_off"; text: "No input devices" }
  Repeater { model: root.sorted(Sys.sources); SetDevice { required property var modelData; required property int index; last: index === Sys.sources.length - 1; icon: "mic"; name: Sys.nodeName(modelData); on: modelData.id === Sys.mic?.id; onClicked: Sys.useSource(modelData) } }
}
