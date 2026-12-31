import QtQuick
import QtQuick.Layouts
import Quickshell.Networking
import Quickshell.Bluetooth
import qs.core
import qs.services
import qs.ui

// The quick toggles. Right click one to open its settings page.
GridLayout {
  id: root
  signal page(string id)
  property int tileH: 68
  readonly property var tiles: [
    { icon: Net.icon, n: "Wi-Fi", s: Net.label, on: Networking.wifiEnabled && !!Net.wifi, off: !Net.wifi, page: "network", go: () => Networking.wifiEnabled = !Networking.wifiEnabled },
    { icon: "bluetooth", n: "Bluetooth", s: Bluetooth.devices.values.find((d) => d.connected)?.name ?? (Bluetooth.defaultAdapter?.enabled ? "On" : "Off"), on: Bluetooth.defaultAdapter?.enabled ?? false, off: !Bluetooth.defaultAdapter, page: "bluetooth", go: () => Bluetooth.defaultAdapter.enabled = !Bluetooth.defaultAdapter.enabled },
    { icon: "bedtime", n: "Night light", s: Cfg.o.night.on ? Cfg.o.night.temp + " K" : "Off", on: Cfg.o.night.on, page: "displays", go: () => Cfg.toggle("night.on") },
    { icon: "do_not_disturb_on", n: "Quiet", s: Cfg.o.notif.dnd ? "On" : "Off", on: Cfg.o.notif.dnd, page: "notifications", go: () => Cfg.toggle("notif.dnd") },
    { icon: "sports_esports", n: "Game mode", s: Sys.game ? "Effects off" : "Off", on: Sys.game, page: "windows", go: () => Sys.game = !Sys.game },
    { icon: "coffee", n: "Keep awake", s: Sys.awake ? "On" : "Off", on: Sys.awake, page: "power", go: () => Sys.awake = !Sys.awake }
  ]
  columns: 2; columnSpacing: 8; rowSpacing: 8; uniformCellWidths: true
  Repeater {
    model: 6
    Rectangle {
      id: tile
      required property int index
      readonly property var d: root.tiles[index]
      Layout.fillWidth: true; implicitHeight: root.tileH
      radius: tm.pressed ? 14 : d.on ? 20 : height / 2
      color: d.on ? Theme.accent : Theme.high
      opacity: d.off ? 0.45 : 1
      readonly property color ink: d.on ? Theme.ink : Theme.fg
      Accessible.role: Accessible.CheckBox
      Accessible.name: tile.d.n
      Accessible.description: tile.d.s
      Accessible.checked: tile.d.on
      Accessible.onPressAction: if (!tile.d.off) tile.d.go()
      Behavior on radius { Move { base: 300 } }
      Behavior on color { ColorAnimation { duration: Theme.ms(200) } }
      Ripple { area: tm; ink: tile.ink }
      RowLayout {
        anchors { fill: parent; leftMargin: 12; rightMargin: 14 }
        spacing: 12
        Rectangle { implicitWidth: 40; implicitHeight: 40; radius: 20; color: tile.d.on ? Theme.tint(Theme.ink, 0.12) : Theme.secondC; Icon { anchors.centerIn: parent; name: tile.d.icon; on: tile.d.on; color: tile.d.on ? tile.ink : Theme.secondInk } }
        ColumnLayout {
          spacing: 0; Layout.fillWidth: true
          Txt { Layout.fillWidth: true; text: tile.d.n; step: -1; weight: Font.Bold; color: tile.ink }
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
