import QtQuick
import qs.core
import qs.services
import qs.ui

// Capture card of the game bar: screen recording and screenshots, using Recorder and the existing capture tools.
Item {
  id: root
  property bool frozen: false
  property var snap: ({})
  property string screenName: ""
  signal started()
  readonly property bool on: frozen ? !!snap?.capture?.on : Recorder.on
  readonly property string time: frozen ? (snap?.capture?.time ?? "") : Recorder.time
  function shut() { root.started() }
  Row {
    x: 0; y: 0; spacing: 10
    Rectangle {
      width: 26; height: 26; radius: 13; color: root.on ? Theme.badC : Theme.ctl
      Icon { anchors.centerIn: parent; name: "screen_record"; size: 16; color: root.on ? Theme.badInk : Theme.dim; on: true }
    }
    Txt { anchors.verticalCenter: parent.verticalCenter; text: root.on ? "Recording · " + root.time : "Screen recorder"; step: -1; weight: Font.DemiBold; color: root.on ? Theme.bad : Theme.fg }
  }
  Row {
    x: 0; y: 46; spacing: 8
    GameButton {
      width: (root.width - 8) / 2
      icon: "fullscreen"; text: "Fullscreen"
      enabled: !root.frozen && !root.on
      onClicked: { root.shut(); Recorder.start(false, root.screenName || "screen") }
    }
    GameButton {
      width: (root.width - 8) / 2
      icon: "screenshot_region"; text: "Area"
      enabled: !root.frozen && !root.on
      onClicked: { root.shut(); Recorder.start(true, root.screenName || "screen") }
    }
  }
  Row {
    x: 0; y: 90; spacing: 8
    GameButton {
      width: (root.width - 8) / 2
      icon: "screenshot"; text: "Screenshot"
      enabled: !root.frozen
      onClicked: { root.shut(); Sys.sh("hyprshot -m region --output-folder ~/Pictures/Screenshots") }
    }
    GameButton {
      width: (root.width - 8) / 2
      icon: "stop"; text: "Stop"
      danger: true
      enabled: !root.frozen && root.on
      onClicked: Recorder.stop()
    }
  }
}
