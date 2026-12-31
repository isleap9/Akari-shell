import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Networking

// The frame's utility cards: keep awake, recording and quick toggles. In the bottom corner, and under the sidebar.
ColumnLayout {
  id: root
  required property var bar
  spacing: 12
  function page(id) { bar.close(); Sys.sh("qs -c akari ipc call shell page " + id) }
  component Box: Rectangle { Layout.fillWidth: true; radius: 18; color: Theme.card }
  component Badge: Rectangle { id: bd; property string icon; property bool on: false; implicitWidth: 42; implicitHeight: 42; radius: 21; color: on ? Theme.accent : Theme.secondC; Behavior on color { ColorAnimation { duration: Theme.ms(200) } } Icon { anchors.centerIn: parent; name: bd.icon; on: bd.on; size: 22; color: bd.on ? Theme.ink : Theme.secondInk } }
  component Words: ColumnLayout { id: wd; property string one; property string two; Layout.fillWidth: true; spacing: 0; Txt { Layout.fillWidth: true; text: wd.one } Txt { Layout.fillWidth: true; text: wd.two; step: -2; color: Theme.dim } }

  Box {
    implicitHeight: 66
    RowLayout {
      anchors { fill: parent; leftMargin: 14; rightMargin: 14 } spacing: 14
      Badge { icon: "coffee"; on: Sys.awake }
      Words { one: "Keep awake"; two: Sys.awake ? "The screen stays on" : "Normal power management" }
      Toggle { on: Sys.awake; onToggled: Sys.awake = !Sys.awake }
    }
  }
  Box {
    implicitHeight: 118
    ColumnLayout {
      anchors { fill: parent; margins: 12; leftMargin: 14; rightMargin: 14 } spacing: 10
      RowLayout { spacing: 14; Badge { icon: "screen_record"; on: Recorder.on } Words { one: "Screen recorder"; two: Recorder.on ? "Recording  " + Recorder.time : "Not recording" } }
      RowLayout {
        spacing: 8
        Btn { Layout.fillWidth: true; h: 40; danger: Recorder.on; icon: Recorder.on ? "stop" : "screen_record"; text: Recorder.on ? "Stop" : "Screen"; onClicked: { const on = Recorder.on; root.bar.close(); on ? Recorder.stop() : Recorder.start(false, root.bar.screen.name) } }
        Btn { Layout.fillWidth: true; h: 40; visible: !Recorder.on; icon: "crop_free"; text: "Area"; onClicked: { root.bar.close(); Recorder.start(true) } }
        Btn { h: 40; icon: "screenshot_region"; Accessible.name: "Capture menu"; onClicked: root.bar.open("capture", null) }
      }
    }
  }
  Box {
    implicitHeight: 100
    Txt { x: 14; y: 12; text: "Quick toggles" }
    RowLayout {
      anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 12 } spacing: 6
      Repeater {
        model: [
          { icon: "wifi", on: Networking.wifiEnabled && !!Net.wifi, off: !Net.wifi, page: "network", go: () => Networking.wifiEnabled = !Networking.wifiEnabled },
          { icon: "bluetooth", on: Bluetooth.defaultAdapter?.enabled ?? false, off: !Bluetooth.defaultAdapter, page: "bluetooth", go: () => Bluetooth.defaultAdapter.enabled = !Bluetooth.defaultAdapter.enabled },
          { icon: "mic", on: !!Sys.mic?.audio && !Sys.mic.audio.muted, off: !Sys.mic?.audio, page: "sound", go: () => Sys.mic.audio.muted = !Sys.mic.audio.muted },
          { icon: "settings", on: false, page: "bar", go: () => root.page("bar") },
          { icon: "sports_esports", on: Sys.game, page: "windows", go: () => Sys.game = !Sys.game },
          { icon: "bedtime", on: Cfg.o.night.on, page: "displays", go: () => Cfg.toggle("night.on") },
          { icon: "notifications_off", on: Cfg.o.notif.dnd, page: "notifications", go: () => Cfg.toggle("notif.dnd") }]
        Rectangle {
          id: q
          required property var modelData
          Layout.fillWidth: true; Layout.preferredWidth: qm.pressed ? 58 : 48; implicitHeight: 44
          Behavior on Layout.preferredWidth { Move { base: 260 } }
          radius: qm.pressed ? 10 : modelData.on ? 14 : 22; color: modelData.on ? Theme.accent : Theme.high; opacity: modelData.off ? 0.4 : 1
          Behavior on radius { Move { base: 260 } }
          Behavior on color { ColorAnimation { duration: Theme.ms(180) } }
          Ripple { area: qm; ink: q.modelData.on ? Theme.ink : Theme.fg }
          Icon { anchors.centerIn: parent; name: q.modelData.icon; on: q.modelData.on; size: 22; color: q.modelData.on ? Theme.ink : Theme.dim }
          MouseArea { id: qm; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton; cursorShape: Qt.PointingHandCursor; onClicked: (e) => { if (e.button === Qt.RightButton) root.page(q.modelData.page); else if (!q.modelData.off) q.modelData.go() } }
        }
      }
    }
  }
}
