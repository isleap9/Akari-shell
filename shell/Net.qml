pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Networking

Singleton {
  readonly property var devices: Networking.devices.values
  readonly property var wifi: devices.find((d) => d.type === DeviceType.Wifi) ?? null
  readonly property bool wired: devices.some((d) => d.type === DeviceType.Wired && d.connected)
  readonly property var network: wifi?.networks.values.find((n) => n.connected) ?? null
  readonly property string label: network ? network.name : wired ? "Wired" : wifi && !Networking.wifiEnabled ? "Off" : "Not connected"
  readonly property string icon: network ? bars(network.signalStrength) : wired ? "lan" : "wifi_off"
  function bars(s) { return s > 0.75 ? "signal_wifi_4_bar" : s > 0.5 ? "network_wifi_3_bar" : s > 0.25 ? "network_wifi_2_bar" : "network_wifi_1_bar" }
}
