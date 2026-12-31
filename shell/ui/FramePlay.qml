import QtQuick
import QtQuick.Layouts
import qs.core
import qs.services
// Previous, play and next.
RowLayout {
  id: k3
  property int size: 24
  property var hue: Theme
  readonly property var p: Media.player
  spacing: 4
  Pad { hue: k3.hue; tone: "tonal"; icon: "skip_previous"; size: k3.size; enabled: k3.p?.canGoPrevious ?? false; onClicked: k3.p.previous() }
  Pad { hue: k3.hue; Layout.fillWidth: true; icon: k3.p?.isPlaying ? "pause" : "play_arrow"; size: k3.size; on: k3.p?.isPlaying ?? false; enabled: k3.p?.canTogglePlaying ?? false; onClicked: k3.p.togglePlaying() }
  Pad { hue: k3.hue; tone: "tonal"; icon: "skip_next"; size: k3.size; enabled: k3.p?.canGoNext ?? false; onClicked: k3.p.next() }
}
