import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Hyprland
import Quickshell.Networking
import Quickshell.Services.UPower
import Quickshell.Wayland
import Quickshell.Widgets

// The small panels of the frame bar: what its icons show when you point at them, the levels, and the corner drawers.
Item {
  id: root
  required property var bar
  required property string kind
  readonly property var kinds: ({ net, blue, sound, battery, layout, window, levels, notices, tools })
  implicitWidth: ld.implicitWidth + 32; implicitHeight: ld.implicitHeight + 32
  Loader { id: ld; x: 16; y: 16; sourceComponent: root.kinds[root.kind] ?? null }
  function page(id) { bar.close(); Sys.sh("qs -c akari ipc call shell page " + id) }

  component Head: Txt { Layout.fillWidth: true; weight: Font.Bold; step: 1 }
  component Sub: Txt { Layout.fillWidth: true; step: -2; color: Theme.dim }
  // A row to press, highlighted while it is the one in use.
  component Pickable: Rectangle {
    id: pk
    property string icon
    property string label
    property bool on: false
    property bool busy: false
    signal picked()
    Layout.fillWidth: true; implicitHeight: 42; radius: on ? 14 : 21
    color: on ? Theme.secondC : "transparent"
    Behavior on color { ColorAnimation { duration: Theme.ms(180) } }
    Ripple { area: pm; ink: Theme.fg }
    Icon { id: pi; x: 12; anchors.verticalCenter: parent.verticalCenter; name: pk.icon; on: pk.on; size: 20; color: pk.on ? Theme.secondInk : Theme.fg }
    Txt { anchors { left: pi.right; right: parent.right; leftMargin: 10; rightMargin: 12; verticalCenter: parent.verticalCenter } text: pk.label; step: -1; opacity: pk.busy ? 0.5 : 1; weight: pk.on ? Font.Bold : Font.Normal; color: pk.on ? Theme.secondInk : Theme.fg }
    MouseArea { id: pm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pk.picked() }
  }
  component More: Btn { property string to; Layout.fillWidth: true; Layout.topMargin: 4; h: 38; icon: "settings"; text: "Settings"; onClicked: root.page(to) }

  Component {
    id: net
    ColumnLayout {
      spacing: 4; width: 280
      RowLayout {
        Head { text: Net.wifi ? "Wi-Fi" : "Network" }
        Toggle { visible: !!Net.wifi; on: Networking.wifiEnabled; onToggled: Networking.wifiEnabled = !Networking.wifiEnabled }
      }
      Sub { text: Net.label }
      Repeater {
        model: ScriptModel { values: Net.wifi && Networking.wifiEnabled ? Net.wifi.networks.values.filter((n) => n.name).sort((a, b) => (b.connected - a.connected) || (b.known - a.known) || (b.signalStrength - a.signalStrength)).slice(0, 6) : [] }
        Pickable {
          required property var modelData
          icon: Net.bars(modelData.signalStrength); label: modelData.name; on: modelData.connected; busy: modelData.stateChanging
          // New secured networks need a password, which the settings page asks for.
          onPicked: modelData.connected ? modelData.disconnect() : modelData.known ? modelData.connect() : root.page("network")
        }
      }
      More { to: "network" }
    }
  }
  Component {
    id: blue
    ColumnLayout {
      readonly property var a: Bluetooth.defaultAdapter
      spacing: 4; width: 280
      RowLayout { Head { text: "Bluetooth" } Toggle { visible: !!a; on: a?.enabled ?? false; onToggled: a.enabled = !a.enabled } }
      Sub { text: !a ? "No adapter found" : !a.enabled ? "Off" : (Bluetooth.devices.values.filter((d) => d.connected).length || "Nothing") + " connected" }
      Repeater {
        model: ScriptModel { values: a?.enabled ? Bluetooth.devices.values.filter((d) => d.name && (d.paired || d.connected)).sort((x, y) => y.connected - x.connected).slice(0, 6) : [] }
        Pickable {
          required property var modelData
          icon: modelData.connected ? "bluetooth_connected" : "bluetooth"; label: modelData.name + (modelData.batteryAvailable ? "  " + Math.round(modelData.battery * 100) + "%" : ""); on: modelData.connected
          onPicked: modelData.connected ? modelData.disconnect() : modelData.connect()
        }
      }
      More { to: "bluetooth" }
    }
  }
  Component {
    id: sound
    ColumnLayout {
      spacing: 4; width: 300
      Head { text: "Output" }
      Repeater { model: ScriptModel { values: Sys.sinks } Pickable { required property var modelData; icon: "speaker"; label: Sys.nodeName(modelData); on: modelData === Sys.sink; onPicked: Sys.useSink(modelData) } }
      Slide { Layout.fillWidth: true; Layout.topMargin: 6; h: 38; icon: Sys.volumeIcon; to: Sys.maxVolume; value: Sys.muted ? 0 : Sys.volume; onMoved: (v) => Sys.setVolume(v) }
      Slide { Layout.fillWidth: true; h: 38; visible: !!Sys.mic?.audio; icon: Sys.mic?.audio?.muted ? "mic_off" : "mic"; value: Sys.mic?.audio?.volume ?? 0; onMoved: (v) => Sys.mic.audio.volume = v }
      More { to: "sound" }
    }
  }
  Component {
    id: battery
    ColumnLayout {
      id: bt
      readonly property var d: UPower.displayDevice
      readonly property int mins: Math.round((UPower.onBattery ? d?.timeToEmpty : d?.timeToFull) / 60) || 0
      spacing: 6; width: 300
      Head { text: Math.round((bt.d?.percentage ?? 0) * 100) + "%" }
      Sub { text: (bt.mins ? Math.floor(bt.mins / 60) + "h " + bt.mins % 60 + "m " + (UPower.onBattery ? "left" : "until full") : UPower.onBattery ? "On battery" : "Plugged in") }
      Seg { options: [[PowerProfile.PowerSaver, "Saver"], [PowerProfile.Balanced, "Balanced"], [PowerProfile.Performance, "Fast"]].filter((x) => x[0] !== PowerProfile.Performance || PowerProfiles.hasPerformanceProfile); value: PowerProfiles.profile; onPicked: (v) => PowerProfiles.profile = v }
    }
  }
  Component {
    id: layout
    ColumnLayout {
      spacing: 4; width: 220
      Head { text: "Keyboard" }
      Repeater {
        model: Sys.layouts
        Pickable { required property string modelData; required property int index; icon: "keyboard"; label: Sys.options("layouts").find((l) => l[0] === modelData)?.[1] ?? modelData.toUpperCase(); on: index === Sys.layoutNow; onPicked: Sys.sh("hyprctl switchxkblayout all " + index) }
      }
      More { to: "keyboard" }
    }
  }
  // The active window, live.
  Component {
    id: window
    ColumnLayout {
      id: wn
      readonly property var act: ToplevelManager.activeToplevel
      spacing: 10; width: 400
      RowLayout {
        spacing: 10
        AppIcon { size: 32; icon: Sys.iconFor(wn.act?.appId ?? "") }
        ColumnLayout { spacing: 0; Txt { Layout.fillWidth: true; text: wn.act?.title || "Desktop"; weight: Font.Bold } Sub { visible: text; text: wn.act?.appId ?? "" } }
        Btn { visible: !!wn.act; h: 34; flat: true; icon: "close"; onClicked: { wn.act.close(); root.bar.close() } }
      }
      ClippingRectangle {
        visible: shot.hasContent
        Layout.fillWidth: true; radius: 16; color: Theme.card
        implicitHeight: shot.sourceSize.width > 0 ? Math.min(420, 400 * shot.sourceSize.height / shot.sourceSize.width) : 225
        ScreencopyView {
          id: shot
          readonly property real r: sourceSize.width > 0 ? sourceSize.height / sourceSize.width : 1
          anchors.centerIn: parent; height: parent.height; width: Math.min(parent.width, height / r)
          captureSource: wn.act; live: true
        }
      }
    }
  }
  // Volume and brightness at the edge of the frame.
  Component {
    id: levels
    Column {
      id: lv
      readonly property var screen: Bright.screens.find((s) => s.name === root.bar.screen?.name) ?? null
      Component.onCompleted: Bright.look()
      spacing: 12
      Level { icon: Sys.volumeIcon; to: Sys.maxVolume; value: Sys.muted ? 0 : Sys.volume; onMoved: (v) => Sys.setVolume(v) }
      Level { visible: !!lv.screen; icon: "brightness_medium"; value: lv.screen?.v ?? 0; onMoved: (v) => Bright.set(lv.screen.id, v) }
    }
  }
  Component {
    id: notices
    ListView {
      id: list
      property real kept: 80                // so it doesn't collapse while it closes
      onContentHeightChanged: if (Notifs.popups.length && contentHeight > 0) kept = contentHeight
      implicitWidth: Cfg.o.notif.width; implicitHeight: kept
      width: implicitWidth; height: implicitHeight
      spacing: 8; interactive: false
      model: ScriptModel { values: Notifs.popups }
      delegate: Notif {
        id: card
        required property var modelData
        n: modelData; popup: true; width: ListView.view.width; radius: 18
        onClosed: Notifs.hide(modelData)
        HoverHandler { id: hov }
        Timer { running: !hov.hovered && !card.critical; interval: Cfg.o.notif.time * 1000; onTriggered: Notifs.hide(card.modelData) }
      }
      add: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.ms(220) } }
      displaced: Transition { Move { property: "y"; base: 340 } NumberAnimation { property: "opacity"; to: 1; duration: Theme.ms(120) } }
    }
  }
  // The bottom corner: toggles and recording.
  Component {
    id: tools
    ColumnLayout {
      spacing: 10; width: 400
      Tiles { Layout.fillWidth: true; tileH: 60; onPage: (id) => root.page(id) }
      RowLayout {
        spacing: 8
        Btn { Layout.fillWidth: true; h: 44; danger: Recorder.on; icon: Recorder.on ? "stop" : "videocam"; text: Recorder.on ? Recorder.time : "Record"; onClicked: { const on = Recorder.on; root.bar.close(); on ? Recorder.stop() : Recorder.start(false, root.bar.screen.name) } }
        Btn { visible: !Recorder.on; Layout.fillWidth: true; h: 44; icon: "crop_free"; text: "Area"; onClicked: { root.bar.close(); Recorder.start(true) } }
        Btn { Layout.fillWidth: true; h: 44; icon: "screenshot_region"; text: "Capture"; onClicked: root.bar.open("capture", null) }
      }
    }
  }
}
