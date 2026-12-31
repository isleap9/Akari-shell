import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Networking
import qs.core
import qs.services
import qs.settings.pieces
// Settings > Network: Wi-Fi, the networks around you and the wired connection.
ColumnLayout {
  id: root
  spacing: 2
  property string asking: ""
  property bool failed: false
  Component.onCompleted: if (Net.wifi) Net.wifi.scannerEnabled = true
  Component.onDestruction: if (Net.wifi) Net.wifi.scannerEnabled = false
  readonly property bool on: Networking.wifiEnabled && !!Net.wifi
  SetInfo { visible: Net.wired; first: true; last: true; icon: "lan"; tint: Theme.accent; title: "Wired"; value: "Connected" }
  SetFlip { Layout.topMargin: Net.wired ? 14 : 0; first: true; pt: 14; title: "Wi-Fi"; hint: Net.wifi ? Net.label : "No Wi-Fi adapter found"; enabled: !!Net.wifi; on: root.on; onToggled: Networking.wifiEnabled = !Networking.wifiEnabled }
  SetEmpty { visible: !nets.count; icon: root.on ? "wifi_find" : "wifi_off"; text: root.on ? "Looking for networks" : Net.wifi ? "Wi-Fi is off" : "No Wi-Fi here" }
  Repeater {
    id: nets
    model: ScriptModel { values: root.on ? Net.wifi.networks.values.filter((n) => n.name).sort((a, b) => (b.connected - a.connected) || (b.known - a.known) || (b.signalStrength - a.signalStrength)) : [] }
    SetRow {
      id: ap
      required property var modelData
      readonly property bool open: modelData.security === WifiSecurityType.Open || modelData.security === WifiSecurityType.Owe
      readonly property bool asks: root.asking === modelData.name
      title: modelData.name; icon: Net.bars(modelData.signalStrength); tint: modelData.connected ? Theme.accent : Theme.dim
      bad: asks && root.failed
      hint: bad ? "That didn't work. Check the password and try again" : modelData.stateChanging ? "Working…" : modelData.connected ? "Connected" : modelData.known ? "Saved" : open ? "Open" : "Secured"
      function join() {
        const n = modelData
        root.failed = false
        if (n.connected) n.disconnect()
        else if (asks) { n.connectWithPsk(psk.text); root.asking = "" }
        else if (n.known || open) n.connect()
        else { root.asking = n.name; psk.input.forceActiveFocus() }
      }
      Connections { target: ap.modelData; ignoreUnknownSignals: true; function onConnectionFailed(reason) { root.asking = ap.modelData.name; root.failed = true } }
      SetInput { id: psk; visible: ap.asks; secret: true; hint: "Password"; Layout.preferredWidth: Math.min(200, ap.width / 3); onReturned: ap.join() }
      SetTap { visible: ap.modelData.known && !ap.modelData.connected; tone: "text"; text: "Forget"; label: "Forget " + ap.title; onClicked: ap.modelData.forget() }
      SetTap { tone: ap.asks ? "filled" : "tonal"; text: ap.modelData.connected ? "Disconnect" : "Connect"; label: text + ", " + ap.title; onClicked: ap.join() }
    }
  }
  SetLink { last: true; icon: "settings_ethernet"; title: "Advanced connections"; hint: "VPN, fixed addresses and more"; onClicked: Sys.sh("nm-connection-editor") }
}
