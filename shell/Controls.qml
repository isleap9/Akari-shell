import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Networking
import Quickshell.Bluetooth

// Quick settings and notifications. Right click a tile to open its settings page.
Item {
  id: root
  required property var bar
  implicitWidth: 420; implicitHeight: body.implicitHeight + 40
  readonly property var tiles: [
    { icon: Net.icon, n: "Wi-Fi", s: Net.label, on: Networking.wifiEnabled && !!Net.wifi, off: !Net.wifi, page: "network", go: () => Networking.wifiEnabled = !Networking.wifiEnabled },
    { icon: "bluetooth", n: "Bluetooth", s: Bluetooth.devices.values.find((d) => d.connected)?.name ?? (Bluetooth.defaultAdapter?.enabled ? "On" : "Off"), on: Bluetooth.defaultAdapter?.enabled ?? false, off: !Bluetooth.defaultAdapter, page: "bluetooth", go: () => Bluetooth.defaultAdapter.enabled = !Bluetooth.defaultAdapter.enabled },
    { icon: "bedtime", n: "Night light", s: Cfg.o.night.on ? Cfg.o.night.temp + " K" : "Off", on: Cfg.o.night.on, page: "displays", go: () => Cfg.toggle("night.on") },
    { icon: "do_not_disturb_on", n: "Quiet", s: Cfg.o.notif.dnd ? "On" : "Off", on: Cfg.o.notif.dnd, page: "notifications", go: () => Cfg.toggle("notif.dnd") },
    { icon: "sports_esports", n: "Game mode", s: Sys.game ? "Effects off" : "Off", on: Sys.game, page: "windows", go: () => Sys.game = !Sys.game },
    { icon: "coffee", n: "Keep awake", s: Sys.awake ? "On" : "Off", on: Sys.awake, page: "power", go: () => Sys.awake = !Sys.awake }
  ]
  function page(id) { bar.close(); Sys.sh("qs -c akari ipc call shell page " + id) }
  ColumnLayout {
    id: body
    anchors { fill: parent; margins: 20 }
    spacing: 12
    GridLayout {
      Layout.fillWidth: true
      columns: 2; columnSpacing: 8; rowSpacing: 8; uniformCellWidths: true
      Repeater {
        model: 6
        Rectangle {
          id: tile
          required property int index
          readonly property var d: root.tiles[index]
          Layout.fillWidth: true; implicitHeight: 64
          radius: d.on ? Theme.inner : 32
          color: d.on ? Theme.accent : Theme.card
          opacity: d.off ? 0.45 : 1
          readonly property color ink: d.on ? Theme.ink : Theme.fg
          Behavior on radius { NumberAnimation { duration: Theme.ms(280); easing.type: Easing.OutCubic } }
          Behavior on color { ColorAnimation { duration: Theme.ms(200) } }
          Rectangle { anchors.fill: parent; radius: parent.radius; color: tile.ink; opacity: tm.pressed ? 0.14 : tm.containsMouse ? 0.07 : 0 }
          RowLayout {
            anchors { fill: parent; leftMargin: 18; rightMargin: 14 }
            spacing: 12
            Icon { name: tile.d.icon; on: tile.d.on; color: tile.ink }
            ColumnLayout {
              spacing: 0; Layout.fillWidth: true
              Txt { Layout.fillWidth: true; text: tile.d.n; step: -1; font.weight: Font.Bold; color: tile.ink }
              Txt { Layout.fillWidth: true; text: tile.d.s; step: -3; color: tile.d.on ? tile.ink : Theme.dim }
            }
          }
          MouseArea {
            id: tm
            anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton; cursorShape: Qt.PointingHandCursor
            onClicked: (e) => { if (e.button === Qt.RightButton) root.page(tile.d.page); else if (!tile.d.off) tile.d.go() }
          }
        }
      }
    }
    RowLayout {
      spacing: 8
      Slide { Layout.fillWidth: true; h: 48; icon: Sys.volumeIcon; to: Sys.maxVolume; value: Sys.muted ? 0 : Sys.volume; onMoved: (v) => Sys.setVolume(v) }
      Btn { h: 48; icon: "tune"; onClicked: root.page("sound") }
    }
    RowLayout {
      Layout.topMargin: 4
      Txt { Layout.fillWidth: true; text: Notifs.count ? "Notifications" : "No notifications"; font.weight: Font.Bold; color: Notifs.count ? Theme.fg : Theme.dim }
      Btn { h: 32; visible: Notifs.count > 0; text: "Clear"; onClicked: Notifs.clear() }
    }
    ListView {
      Layout.fillWidth: true; Layout.fillHeight: true
      Layout.preferredHeight: Math.min(contentHeight, 300)
      visible: Notifs.count > 0
      clip: true; spacing: 8
      model: ScriptModel { values: Notifs.all.slice().reverse() }
      delegate: Notif { required property var modelData; n: modelData; width: ListView.view.width }
      remove: Transition { NumberAnimation { property: "opacity"; to: 0; duration: Theme.ms(160) } }
      displaced: Transition { Move { property: "y"; base: 280 } }
    }
    Item { Layout.fillHeight: true; visible: !Notifs.count }
    RowLayout {
      spacing: 8
      Txt { Layout.fillWidth: true; text: Quickshell.env("USER") ?? ""; color: Theme.dim; step: -1 }
      Btn { flat: true; icon: "settings"; onClicked: root.page("bar") }
      Btn { flat: true; icon: "lock"; onClicked: { root.bar.close(); Sys.lock() } }
      Btn { flat: true; icon: "power_settings_new"; onClicked: root.bar.open("session", null) }
    }
  }
}
