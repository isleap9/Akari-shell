import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

// Quick settings as a full-height sidebar: toggles, volume, notifications, and calendar, to-do and timer at the bottom.
Item {
  id: root
  required property var bar
  implicitWidth: 440; implicitHeight: 900
  Component.onCompleted: Bright.look()
  function page(id) { bar.close(); Sys.sh("qs -c akari ipc call shell page " + id) }
  property string up: ""
  FileView { path: "/proc/uptime"; onLoaded: { const m = Math.floor(parseFloat(text()) / 60), h = Math.floor(m / 60); root.up = "Up " + (h >= 24 ? Math.floor(h / 24) + "d " : "") + (h ? h % 24 + "h " : "") + m % 60 + "m" } }
  component Box: Rectangle { Layout.fillWidth: true; radius: 20; color: Theme.card }

  ColumnLayout {
    anchors { fill: parent; margins: 12 }
    spacing: 10
    RowLayout {
      spacing: 10; Layout.leftMargin: 6
      MShape { size: 40; color: Theme.primaryC; Txt { anchors.centerIn: parent; text: (Quickshell.env("USER") ?? "?").charAt(0).toUpperCase(); step: 3; weight: Font.Bold; color: Theme.primaryInk } }
      Txt { Layout.fillWidth: true; text: root.up; color: Theme.dim; step: -1 }
      Row {
        spacing: 3
        Btn { icon: "settings"; onClicked: root.page("bar") }
        Btn { icon: "lock"; onClicked: { root.bar.close(); Sys.lock() } }
        Btn { icon: "power_settings_new"; danger: true; onClicked: root.bar.open("session", null) }
      }
    }
    Box {
      implicitHeight: sl.implicitHeight + 20
      ColumnLayout {
        id: sl
        anchors { left: parent.left; right: parent.right; margins: 12; verticalCenter: parent.verticalCenter }
        spacing: 4
        Slide { Layout.fillWidth: true; h: 38; icon: Sys.volumeIcon; to: Sys.maxVolume; value: Sys.muted ? 0 : Sys.volume; onMoved: (v) => Sys.setVolume(v) }
        Slide { Layout.fillWidth: true; h: 38; visible: !!Sys.mic?.audio; icon: Sys.mic?.audio?.muted ? "mic_off" : "mic"; value: Sys.mic?.audio?.volume ?? 0; onMoved: (v) => Sys.mic.audio.volume = v }
        Repeater {
          model: Bright.screens.length
          RowLayout {
            id: br
            required property int index
            readonly property var d: Bright.screens[index]
            Layout.fillWidth: true; spacing: 10
            Slide { Layout.fillWidth: true; h: 38; icon: "brightness_medium"; value: br.d.v; onMoved: (v) => Bright.set(br.d.id, v) }
            Txt { visible: Bright.screens.length > 1; text: br.d.name; step: -3; color: Theme.dim; Layout.preferredWidth: 62 }
          }
        }
      }
    }
    Box {
      implicitHeight: tl.implicitHeight + 20
      Tiles { id: tl; tileH: 60; anchors { left: parent.left; right: parent.right; margins: 10; verticalCenter: parent.verticalCenter } onPage: (id) => root.page(id) }
    }
    Box {
      Layout.fillHeight: true; Layout.minimumHeight: 60
      NotifList { id: list; past: tools.past; anchors { fill: parent; margins: 8; bottomMargin: 52 } }
      Column {
        visible: !list.count && parent.height > 170
        anchors { centerIn: parent; verticalCenterOffset: -20 }
        spacing: 10
        MShape { anchors.horizontalCenter: parent.horizontalCenter; size: 84; color: Theme.high; Icon { anchors.centerIn: parent; name: "notifications_active"; size: 40; color: Theme.dim } }
        Txt { anchors.horizontalCenter: parent.horizontalCenter; text: "Nothing new"; color: Theme.dim }
      }
      RowLayout {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 8; leftMargin: 16 }
        spacing: 3
        Txt { Layout.fillWidth: true; text: tools.past ? "Earlier" : Notifs.count === 1 ? "1 notification" : Notifs.count + " notifications"; step: -1; color: Theme.dim }
        Btn { h: 36; on: tools.past; icon: "history"; Accessible.name: "Earlier notifications"; onClicked: tools.past = !tools.past }
        Btn { h: 36; on: Cfg.o.notif.dnd; icon: Cfg.o.notif.dnd ? "notifications_off" : "notifications"; Accessible.name: "Quiet"; onClicked: Cfg.toggle("notif.dnd") }
        Btn { h: 36; icon: "clear_all"; text: "Clear"; enabled: list.count > 0; onClicked: tools.past ? Notifs.forget() : Notifs.clear() }
      }
    }
    Box {
      id: tools
      property bool past: false
      implicitHeight: 316
      SideTools { anchors { fill: parent; margins: 10 } }
    }
  }
}
