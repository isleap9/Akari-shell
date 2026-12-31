import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Services.UPower
// The status icons of the frame bar. Which ones show is up to Settings > Bar > Status icons.
Along {
  id: root
  required property var bar
  required property int size
  required property color ink
  readonly property var c: Cfg.o.status
  readonly property bool hovers: Cfg.o.drawers.statusHover
  readonly property var bat: UPower.displayDevice
  readonly property bool portable: bat?.isLaptopBattery ?? false
  readonly property var mic: Sys.mic?.audio ?? null
  vertical: bar.vertical
  spacing: 6
  horizontalItemAlignment: Grid.AlignHCenter; verticalItemAlignment: Grid.AlignVCenter

  component Sign: Icon { size: root.size; color: root.ink }
  // A lock's icon takes no room while the lock is off.
  component Latch: Item {
    id: lk
    property bool on: false
    property alias name: sym.name
    property real room: on ? 1 : 0
    Behavior on room { NumberAnimation { duration: Theme.ms(300); easing.type: Easing.OutCubic } }
    visible: room > 0
    implicitWidth: root.vertical ? root.size : root.size * room; implicitHeight: root.vertical ? root.size * room : root.size
    Sign { id: sym; anchors.centerIn: parent; on: true; opacity: lk.room; scale: 0.5 + lk.room / 2 }
    Spot { bar: root.bar; to: "locks"; active: root.hovers }
  }
  readonly property bool watching: c.locks
  property bool counted: false
  function count() { if (watching === counted) return; counted = watching; Locks.users += watching ? 1 : -1 }
  onWatchingChanged: count()
  Component.onCompleted: count()
  Component.onDestruction: if (counted) Locks.users--

  Latch { name: "keyboard_capslock_badge"; on: root.c.locks && Locks.caps }
  Latch { name: "looks_one"; on: root.c.locks && Locks.num }
  Sign { visible: root.c.sound; name: Sys.muted ? "no_sound" : Sys.volume >= 0.5 ? "volume_up" : Sys.volume > 0 ? "volume_down" : "volume_mute"; on: true; Spot { bar: root.bar; to: "sound"; active: root.hovers } }
  Sign { visible: root.c.mic && !!root.mic; name: root.mic && !root.mic.muted && root.mic.volume > 0 ? "mic" : "mic_off"; on: true; Spot { bar: root.bar; to: "sound"; active: root.hovers } }
  Txt { visible: root.c.layout && Sys.layouts.length > 0; text: (Sys.layouts[Sys.layoutNow] ?? "").toLowerCase(); font.family: Cfg.o.fonts.mono; step: -1; color: root.ink; Spot { bar: root.bar; to: "layout"; active: root.hovers } }
  Sign { visible: root.c.net; name: Net.icon === "lan" ? "cable" : Net.icon; Spot { bar: root.bar; to: "net"; active: root.hovers } }
  Sign { visible: root.c.blue; name: !Bluetooth.defaultAdapter?.enabled ? "bluetooth_disabled" : Bluetooth.devices.values.some((d) => d.connected) ? "bluetooth_connected" : "bluetooth"; Spot { bar: root.bar; to: "blue"; active: root.hovers } }
  Repeater {
    model: ScriptModel { values: root.c.blue ? Bluetooth.devices.values.filter((d) => d.state !== BluetoothDeviceState.Disconnected) : [] }
    Sign {
      id: dev
      required property var modelData
      readonly property bool busy: modelData?.state !== BluetoothDeviceState.Connected
      name: { const i = modelData?.icon ?? ""; return i.includes("audio") ? "headphones" : i.includes("gaming") ? "sports_esports" : i.includes("mouse") ? "mouse" : i.includes("keyboard") ? "keyboard" : i.includes("phone") ? "smartphone" : "bluetooth" }
      on: true
      // Blinks while it connects.
      SequentialAnimation on opacity { running: dev.busy && Cfg.o.motion.speed > 0; alwaysRunToEnd: true; loops: Animation.Infinite; NumberAnimation { to: 0; duration: Theme.ms(600); easing.type: Easing.InCubic } NumberAnimation { to: 1; duration: Theme.ms(600); easing.type: Easing.OutCubic } }
      Spot { bar: root.bar; to: "blue"; active: root.hovers }
    }
  }
  // The battery, or the power mode on a PC without one.
  Sign {
    visible: root.c.power; on: true
    readonly property bool charging: [UPowerDeviceState.Charging, UPowerDeviceState.FullyCharged, UPowerDeviceState.PendingCharge].includes(root.bat?.state)
    readonly property int level: Math.max(0, Math.min(6, Math.floor((root.bat?.percentage ?? 0) * 7)))
    name: !root.portable ? (PowerProfiles.profile === PowerProfile.PowerSaver ? "energy_savings_leaf" : PowerProfiles.profile === PowerProfile.Performance ? "rocket_launch" : "balance")
      : root.bat.percentage >= 1 ? (charging ? "battery_charging_full" : "battery_full") : charging ? "battery_charging_" + [20, 30, 50, 60, 80, 90, 90][level] : "battery_" + level + "_bar"
    color: root.portable && UPower.onBattery && root.bat.percentage <= 0.2 ? Theme.bad : root.ink
    Spot { bar: root.bar; to: "battery"; active: root.hovers }
  }
  Sign {
    visible: root.c.bell; name: Cfg.o.notif.dnd ? "notifications_off" : "notifications"; on: Notifs.count > 0
    Rectangle { visible: Notifs.count > 0 && !Cfg.o.notif.dnd; width: 7; height: 7; radius: 4; color: Theme.accent; anchors { right: parent.right; top: parent.top } }
  }
}
