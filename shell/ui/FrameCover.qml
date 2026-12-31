import QtQuick
import QtQuick.Effects
import qs.core
import qs.services
// The cover, cut to a shape that turns while music plays.
Item {
  id: cv
  property string kind: "cookie12"
  property real turn: 0
  readonly property alias shape: plate
  NumberAnimation on turn { running: cv.visible && Cfg.o.motion.speed > 0; paused: running && !(Media.player?.isPlaying ?? false); from: 360; to: 0; duration: 23500; loops: Animation.Infinite }
  Form { id: plate; anchors.fill: parent; kind: cv.kind; turn: cv.turn; color: Theme.ctl }
  Icon { anchors.centerIn: parent; visible: art.status !== Image.Ready; name: "art_track"; size: Math.round(parent.width * 0.46); color: Theme.dim }
  Item { id: cut; anchors.fill: parent; visible: false; layer.enabled: true; layer.smooth: true; Form { anchors.fill: parent; crisp: false; kind: cv.kind; turn: cv.turn; color: "black" } }
  Image { id: art; anchors.fill: parent; visible: false; source: Media.player?.trackArtUrl ?? ""; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(400, 400); asynchronous: true }
  MultiEffect { anchors.fill: parent; visible: art.status === Image.Ready; source: art; maskEnabled: true; maskSource: cut; maskThresholdMin: 0.5; maskSpreadAtMin: 1 }
}
