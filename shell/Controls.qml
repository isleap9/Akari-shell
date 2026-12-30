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
    RowLayout {
      spacing: 6
      MShape {
        size: 48; color: Theme.thirdC
        Txt { anchors.centerIn: parent; text: (Quickshell.env("USER") ?? "?").charAt(0).toUpperCase(); step: 5; weight: Font.Bold; color: Theme.thirdInk }
      }
      ColumnLayout {
        Layout.leftMargin: 8; spacing: 0
        Txt { Layout.fillWidth: true; text: Quickshell.env("USER") ?? ""; step: 2; weight: Font.Bold }
        Txt { Layout.fillWidth: true; text: Qt.formatDate(new Date(), "dddd d MMMM"); step: -2; color: Theme.dim }
      }
      Btn { h: 44; icon: "settings"; onClicked: root.page("bar") }
      Btn { h: 44; icon: "lock"; onClicked: { root.bar.close(); Sys.lock() } }
      Btn { h: 44; danger: true; icon: "power_settings_new"; onClicked: root.bar.open("session", null) }
    }
    GridLayout {
      Layout.fillWidth: true
      columns: 2; columnSpacing: 8; rowSpacing: 8; uniformCellWidths: true
      Repeater {
        model: 6
        Rectangle {
          id: tile
          required property int index
          readonly property var d: root.tiles[index]
          Layout.fillWidth: true; implicitHeight: 68
          radius: tm.pressed ? 14 : d.on ? 20 : 34
          color: d.on ? Theme.accent : Theme.high
          opacity: d.off ? 0.45 : 1
          readonly property color ink: d.on ? Theme.ink : Theme.fg
          Behavior on radius { Move { base: 300 } }
          Behavior on color { ColorAnimation { duration: Theme.ms(200) } }
          Ripple { area: tm; ink: tile.ink }
          RowLayout {
            anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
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
    RowLayout {
      spacing: 8
      Slide { Layout.fillWidth: true; h: 44; icon: Sys.volumeIcon; to: Sys.maxVolume; value: Sys.muted ? 0 : Sys.volume; onMoved: (v) => Sys.setVolume(v) }
      Btn { h: 52; icon: "tune"; onClicked: root.page("sound") }
    }
    RowLayout {
      Layout.topMargin: 4
      Txt { Layout.fillWidth: true; text: Notifs.count ? "Notifications" : "No notifications"; weight: Font.Bold; color: Notifs.count ? Theme.fg : Theme.dim }
      Btn { h: 32; visible: Notifs.count > 0; text: "Clear"; onClicked: Notifs.clear() }
    }
    ListView {
      Layout.fillWidth: true; Layout.fillHeight: true
      Layout.preferredHeight: Math.min(contentHeight, 300)
      visible: Notifs.count > 0
      clip: true; spacing: 3
      model: ScriptModel { values: Notifs.all.slice().reverse() }
      delegate: Notif {
        required property var modelData
        required property int index
        n: modelData; width: ListView.view.width
        // One grouped list: big corners at the ends, small ones between.
        topLeftRadius: index === 0 ? 20 : 5; topRightRadius: topLeftRadius
        bottomLeftRadius: index === ListView.view.count - 1 ? 20 : 5; bottomRightRadius: bottomLeftRadius
      }
      remove: Transition { NumberAnimation { property: "opacity"; to: 0; duration: Theme.ms(160) } }
      displaced: Transition { Move { property: "y"; base: 280 } }
    }
    Item { Layout.fillHeight: true; visible: !Notifs.count }
  }
}
