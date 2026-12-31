import QtQuick
import Quickshell.Widgets
import qs.core
import qs.services
import qs.ui

// Music card of the game bar, driven by Media and MPRIS. Pinned cards show a once-a-second snapshot.
Item {
  id: root
  property bool frozen: false
  property var snap: ({})
  readonly property var m: frozen ? (snap?.media ?? ({ has: false })) : ({
    has: !!Media.player,
    title: Media.player?.trackTitle ?? "",
    artist: Media.player?.trackArtist ?? "",
    album: Media.player?.trackAlbum ?? "",
    art: Media.player?.trackArtUrl ?? "",
    playing: Media.player?.isPlaying ?? false,
    canPrev: Media.player?.canGoPrevious ?? false,
    canPlay: Media.player?.canTogglePlaying ?? false,
    canNext: Media.player?.canGoNext ?? false
  })
  ClippingRectangle {
    x: 0; y: 0; width: 82; height: 82; radius: 16; color: Theme.ctl
    Image { anchors.fill: parent; visible: !!root.m.art; source: root.m.art ?? ""; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(164, 164); asynchronous: true }
    Icon { anchors.centerIn: parent; visible: !root.m.art; name: "music_note"; size: 32; color: Theme.dim; on: true }
  }
  Column {
    x: 94; y: 2; width: Math.max(0, root.width - 94); spacing: 2
    Txt { width: parent.width; text: root.m.has ? (root.m.title || "Unknown title") : "Nothing playing"; step: 0; weight: Font.DemiBold }
    Txt { width: parent.width; visible: !!root.m.artist; text: root.m.artist ?? ""; step: -2; color: Theme.dim }
    Txt { width: parent.width; visible: !!root.m.album; text: root.m.album ?? ""; step: -3; color: Theme.dim }
    Txt { width: parent.width; visible: root.m.has; text: root.m.playing ? "Playing" : "Paused"; step: -3; color: Theme.line }
  }
  Row {
    anchors.horizontalCenter: parent.horizontalCenter
    y: 112
    spacing: 12
    GameButton {
      compact: true
      icon: "skip_previous"
      enabled: !root.frozen && root.m.canPrev
      onClicked: Media.player?.previous()
    }
    GameButton {
      icon: root.m.playing ? "pause" : "play_arrow"
      on: root.m.playing
      enabled: !root.frozen && root.m.canPlay
      onClicked: Media.player?.togglePlaying()
    }
    GameButton {
      compact: true
      icon: "skip_next"
      enabled: !root.frozen && root.m.canNext
      onClicked: Media.player?.next()
    }
  }
}
