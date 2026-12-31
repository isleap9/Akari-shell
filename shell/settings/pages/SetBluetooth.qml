import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import qs.core
import qs.settings.pieces
// Settings > Connected devices.
ColumnLayout {
  id: root
  spacing: 2
  readonly property var a: Bluetooth.defaultAdapter
  readonly property bool on: a?.enabled ?? false
  Component.onDestruction: if (a?.discovering) a.discovering = false
  SetFlip { first: true; pt: 14; title: "Bluetooth"; hint: root.a ? root.a.name : "No Bluetooth adapter found"; enabled: !!root.a; on: root.on; onToggled: root.a.enabled = !root.a.enabled }
  SetEmpty { visible: !devs.count; icon: root.on ? "devices_other" : "bluetooth_disabled"; text: root.on ? "No devices yet" : "Bluetooth is off" }
  Repeater {
    id: devs
    model: ScriptModel { values: root.on ? Bluetooth.devices.values.filter((d) => d.name).sort((x, y) => (y.connected - x.connected) || (y.paired - x.paired)) : [] }
    SetRow {
      id: dev
      required property var modelData
      readonly property var d: modelData
      title: d.name
      hint: d.pairing ? "Pairing…" : d.connected ? "Connected" + (d.batteryAvailable ? " • " + Math.round(d.battery * 100) + "%" : "") : d.paired ? "Saved" : "New"
      icon: d.icon.includes("audio") ? "headphones" : d.icon.includes("gaming") ? "sports_esports" : d.icon.includes("mouse") ? "mouse" : d.icon.includes("keyboard") ? "keyboard" : d.icon.includes("phone") ? "smartphone" : "bluetooth"
      tint: d.connected ? Theme.accent : Theme.dim
      SetTap { visible: dev.d.paired; tone: "text"; text: "Forget"; label: "Forget " + dev.title; onClicked: dev.d.forget() }
      SetTap { tone: "tonal"; text: dev.d.connected ? "Disconnect" : dev.d.paired ? "Connect" : "Pair"; label: text + ", " + dev.title; onClicked: dev.d.connected ? dev.d.disconnect() : dev.d.paired ? dev.d.connect() : dev.d.pair() }
    }
  }
  SetFlip { last: true; icon: "add"; title: "Look for new devices"; enabled: root.on; on: root.a?.discovering ?? false; onToggled: root.a.discovering = !root.a.discovering }
  SetFlip { Layout.topMargin: 14; first: true; last: true; title: "Discoverable"; hint: "Let nearby devices find this PC"; enabled: root.on; on: root.a?.discoverable ?? false; onToggled: root.a.discoverable = !root.a.discoverable }
}
