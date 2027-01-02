import QtQuick
import Quickshell.Widgets
import qs.core
import qs.services
import qs.ui
// The album cover in the bar, in a ring that shows how far the song is. The ring moves in steps: the bar's window covers the screen,
// so every change redraws all of it.
Ring {
  id: root
  property int cell: 40
  readonly property var p: Media.player
  size: cell - 8; eased: false
  color: Cfg.o.look.colorful ? Cover.accent : Theme.accent; track: Theme.faint
  value: p && p.length > 0 ? Math.round(p.position / p.length * 40) / 40 : 0
  Timer { running: root.visible && (root.p?.isPlaying ?? false) && !Sys.game; interval: 4000; repeat: true; triggeredOnStart: true; onTriggered: root.p.positionChanged() }
  ClippingRectangle {
    anchors.centerIn: parent
    width: root.size - 10; height: width; radius: width / 2; color: Theme.secondC
    Image { anchors.fill: parent; source: root.p?.trackArtUrl ?? ""; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(64, 64); asynchronous: true }
    Icon { anchors.centerIn: parent; visible: !root.p?.trackArtUrl; name: "music_note"; size: Math.round(parent.width * 0.7); color: Theme.secondInk }
  }
}
