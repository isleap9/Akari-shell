import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import Quickshell.Bluetooth
import Quickshell.Networking
import qs.core
import qs.services
import qs.ui

// The frame's utility cards: keep awake, recording and quick toggles. In the bottom corner, and under the sidebar.
ColumnLayout {
  id: root
  required property var bar
  spacing: 12
  function page(id) { bar.close(); Sys.sh("qs -c akari ipc call shell page " + id) }
  component Box: Rectangle { Layout.fillWidth: true; radius: 16; color: Theme.card; Behavior on implicitHeight { Move { base: 440 } } }
  component Badge: Rectangle { id: bd; property string icon; property bool on: false; implicitWidth: 48; implicitHeight: 48; radius: 24; color: on ? Theme.second : Theme.secondC; Behavior on color { ColorAnimation { duration: Theme.ms(200) } } Icon { anchors.centerIn: parent; name: bd.icon; size: 32; color: bd.on ? Theme.bg : Theme.secondInk } }
  component Words: ColumnLayout { id: wd; property string one; property string two; Layout.fillWidth: true; spacing: 0; Say { Layout.fillWidth: true; text: wd.one; pt: 14 } Say { Layout.fillWidth: true; text: wd.two; color: Theme.dim } }

  Box {
    implicitHeight: Sys.awake ? 124 : 80; clip: true
    RowLayout {
      x: 16; y: 16; width: parent.width - 32; spacing: 12
      Badge { icon: "coffee"; on: Sys.awake }
      Words { one: "Keep awake"; two: Sys.awake ? "Preventing sleep mode" : "Normal power management" }
      Flip { on: Sys.awake; onToggled: Sys.awake = !Sys.awake }
    }
    Rectangle {
      x: 16; y: 80; width: since.implicitWidth + 24; height: 28; radius: 14; color: Theme.accent; opacity: Sys.awake ? 1 : 0; scale: Sys.awake ? 1 : 0.5
      Behavior on opacity { NumberAnimation { duration: Theme.ms(200) } }
      Behavior on scale { Move { base: 440 } }
      Say { id: since; anchors.centerIn: parent; pt: 11; color: Theme.ink; text: "Active since " + Qt.formatTime(Sys.awakeAt, "HH:mm") }
    }
  }
  Box {
    id: rec
    property bool area: false
    property bool wide: false
    property var files: []
    readonly property string dir: Cfg.path(Cfg.o.record.dir)
    z: 1; implicitHeight: rc.implicitHeight + 32
    Process {
      id: ls
      running: true; command: ["sh", "-c", "ls -1t \"$1\" 2>/dev/null | grep -E '\\.(mp4|mkv|webm)$'", "sh", rec.dir]
      stdout: StdioCollector { onStreamFinished: rec.files = text.split("\n").filter((x) => x) }
    }
    ColumnLayout {
      id: rc
      x: 16; y: 16; width: parent.width - 32; spacing: 12
      RowLayout {
        z: 1; spacing: 12
        Badge { icon: "screen_record"; on: Recorder.on }
        Words { one: "Screen recorder"; two: Recorder.on ? "Running..." : "Ready" }
        Split {
          tonal: false; up: false; enabled: !Recorder.on; icon: rec.area ? "screenshot_region" : "fullscreen"; text: rec.area ? "Region" : "Fullscreen"
          items: [["fullscreen", "Record fullscreen", () => { rec.area = false; clicked() }, !rec.area], ["screenshot_region", "Record region", () => { rec.area = true; clicked() }, rec.area], ["screenshot", "Capture menu", () => root.bar.open("capture", null), false]]
          onClicked: { const area = rec.area, name = root.bar.screen.name; root.bar.close(); Recorder.start(area, name) }
        }
      }
      RowLayout {
        visible: Recorder.on; spacing: 12
        Rectangle { implicitWidth: rt.implicitWidth + 24; implicitHeight: 36; radius: 18; color: Theme.bad; Say { id: rt; anchors.centerIn: parent; text: "REC"; family: Cfg.o.fonts.mono; color: Theme.bg } SequentialAnimation on opacity { running: Recorder.on && Cfg.o.motion.speed > 0; loops: Animation.Infinite; NumberAnimation { to: 0; duration: 600; easing.type: Easing.InCubic } NumberAnimation { to: 1; duration: 1000; easing.type: Easing.OutCubic } } }
        Say { Layout.fillWidth: true; text: "Recording for " + Recorder.time; pt: 14 }
        Pad { icon: "stop"; fill: Theme.bad; ink: Theme.bg; implicitWidth: 56; onClicked: { Recorder.stop(); ls.running = true } }
      }
      RowLayout {
        visible: !Recorder.on; spacing: 8
        Icon { name: "list"; size: 20 }
        Say { Layout.fillWidth: true; text: rec.files.length === 1 ? "1 recording" : rec.files.length + " recordings" }
        Pad { tone: "text"; icon: rec.wide ? "unfold_less" : "unfold_more"; size: 20; pad: 2; enabled: rec.files.length > 0; onClicked: rec.wide = !rec.wide }
      }
      Repeater {
        model: rec.wide && !Recorder.on ? rec.files.slice(0, 4) : []
        RowLayout {
          id: file
          required property string modelData
          spacing: 4
          Say { Layout.fillWidth: true; Layout.leftMargin: 8; text: file.modelData.replace(/\.\w+$/, "").replace("_", "  "); color: Theme.dim }
          Pad { tone: "text"; icon: "play_arrow"; size: 20; pad: 2; onClicked: { Sys.sh("xdg-open " + Sys.q(rec.dir + "/" + file.modelData)); root.bar.close() } }
          Pad { tone: "text"; icon: "folder"; size: 20; pad: 2; onClicked: { Sys.sh("xdg-open " + Sys.q(rec.dir)); root.bar.close() } }
        }
      }
    }
  }
  Box {
    implicitHeight: 24 + 12 + 40 + 32
    Say { x: 16; y: 16; text: "Quick toggles"; pt: 14 }
    RowLayout {
      anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 16 } spacing: 8
      Repeater {
        model: [
          { icon: "wifi", on: Networking.wifiEnabled && !!Net.wifi, off: !Net.wifi, page: "network", go: () => Networking.wifiEnabled = !Networking.wifiEnabled },
          { icon: "bluetooth", on: Bluetooth.defaultAdapter?.enabled ?? false, off: !Bluetooth.defaultAdapter, page: "bluetooth", go: () => Bluetooth.defaultAdapter.enabled = !Bluetooth.defaultAdapter.enabled },
          { icon: "mic", on: !!Sys.mic?.audio && !Sys.mic.audio.muted, off: !Sys.mic?.audio, page: "sound", go: () => Sys.mic.audio.muted = !Sys.mic.audio.muted },
          { icon: "auto_awesome", on: false, page: "ai.chat", go: () => root.bar.toggle("ai", null) },
          { icon: "settings", on: false, page: "bar", go: () => root.page("bar") },
          { icon: "gamepad", on: Sys.game, page: "windows", go: () => Sys.game = !Sys.game },
          { icon: "bedtime", on: Cfg.o.night.on, page: "displays", go: () => Cfg.toggle("night.on") },
          { icon: "notifications_off", on: Cfg.o.notif.dnd, page: "notifications", go: () => Cfg.toggle("notif.dnd") }]
        Pad { required property var modelData; Layout.fillWidth: true; toggle: true; icon: modelData.icon; on: modelData.on; enabled: !modelData.off; onClicked: modelData.go(); onRightClicked: root.page(modelData.page) }
      }
    }
  }
}
