import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Services.UPower
import qs.core
import qs.services
import qs.ui
// The status icons of the frame bar. Which ones show is up to Settings > Bar, on the Status widget.
Along {
  id: root
  required property var bar
  required property int size
  required property color ink
  property int cell: size                // how thick the pill around them is
  readonly property real across: Math.max(0, (cell - size) / 2)
  property bool plain: false             // on a filled pill everything has its ink
  readonly property var c: Cfg.o.status
  readonly property bool hovers: Cfg.o.drawers.statusHover
  readonly property var bat: UPower.displayDevice
  readonly property bool portable: bat?.isLaptopBattery ?? false
  readonly property var mic: Sys.mic?.audio ?? null
  vertical: bar.vertical
  spacing: Math.round(size * 0.6)
  horizontalItemAlignment: Grid.AlignHCenter; verticalItemAlignment: Grid.AlignVCenter

  // Bright while it is on, soft while it is off, and red while it is muted.
  component Sign: Icon { property bool off: false; property bool mute: false; size: root.size; color: root.plain ? root.ink : mute ? Theme.bad : off ? Theme.line : root.ink }
  // An icon that is only there while something is on.
  component Latch: Item {
    id: lk
    property bool on: false
    property alias name: sym.name
    property alias color: sym.color
    property string to: "locks"
    property real room: on ? 1 : 0
    Behavior on room { NumberAnimation { duration: Theme.ms(300); easing.type: Easing.OutCubic } }
    visible: room > 0
    implicitWidth: root.vertical ? root.size : root.size * room; implicitHeight: root.vertical ? root.size * room : root.size
    Sign { id: sym; anchors.centerIn: parent; on: true; opacity: lk.room; scale: 0.5 + lk.room / 2 }
    Tap { bar: root.bar; to: lk.to; hovers: root.hovers && lk.on; enabled: lk.on; across: root.across; side: root.spacing / 2; ink: root.ink }
  }
  readonly property list<QtObject> wants: [Wants { of: Locks; on: root.c.locks }, Wants { of: InUse; on: root.c.inUse }, Wants { of: Downloads; on: root.c.down }]

  Latch { id: talk; name: Dictate.warned ? "speech_to_text" : Dictate.phase === "write" ? "edit_note" : "graphic_eq"; to: "talk"; on: root.c.talk && (Dictate.busy || Dictate.warned); color: root.plain ? root.ink : Dictate.warned ? Theme.bad : Theme.accent }
  Latch { name: Sys.mic?.audio?.muted ? "mic_off" : "mic"; to: "inuse"; on: root.c.inUse && InUse.mic && !(root.c.mic && root.mic) && !(talk.on && InUse.mics.length === 1); color: root.plain ? root.ink : Theme.warn }
  Latch { name: "videocam"; to: "inuse"; on: root.c.inUse && InUse.cam; color: root.plain ? root.ink : Theme.warn }
  Latch { name: Downloads.busy ? "downloading" : "download_done"; to: "downloads"; on: root.c.down && (Downloads.busy || Downloads.done.length > 0); color: root.plain ? root.ink : Theme.accent }
  Latch { name: "keyboard_capslock"; on: root.c.locks && Locks.caps }
  Sign { visible: root.c.sound; name: Sys.muted ? "no_sound" : Sys.volume >= 0.5 ? "volume_up" : Sys.volume > 0 ? "volume_down" : "volume_mute"; on: true; mute: Sys.muted; Tap { bar: root.bar; to: "sound"; hovers: root.hovers; across: root.across; side: root.spacing / 2; ink: root.ink } }
  Sign { visible: root.c.mic && !!root.mic; name: root.mic && !root.mic.muted && root.mic.volume > 0 ? "mic" : "mic_off"; on: true; mute: name === "mic_off"; color: root.plain ? root.ink : mute ? Theme.bad : InUse.mic ? Theme.warn : root.ink; Tap { bar: root.bar; to: InUse.mic ? "inuse" : "sound"; hovers: root.hovers; across: root.across; side: root.spacing / 2; ink: root.ink } }
  Txt { visible: root.c.layout && Sys.layouts.length > 0; text: (Sys.layouts[Sys.layoutNow] ?? "").toLowerCase(); font.family: Cfg.o.fonts.mono; step: -1; color: root.ink; Tap { bar: root.bar; to: "layout"; hovers: root.hovers; across: root.across; side: root.spacing / 2; ink: root.ink } }
  Sign { visible: root.c.net; name: Net.icon === "lan" ? "cable" : Net.icon; on: !off; off: Net.icon === "wifi_off"; Tap { bar: root.bar; to: "net"; hovers: root.hovers; across: root.across; side: root.spacing / 2; ink: root.ink } }
  Sign { visible: root.c.blue; name: !Bluetooth.defaultAdapter?.enabled ? "bluetooth_disabled" : Bluetooth.devices.values.some((d) => d.connected) ? "bluetooth_connected" : "bluetooth"; off: !Bluetooth.defaultAdapter?.enabled; Tap { bar: root.bar; to: "blue"; hovers: root.hovers; across: root.across; side: root.spacing / 2; ink: root.ink } }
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
      Tap { bar: root.bar; to: "blue"; hovers: root.hovers; across: root.across; side: root.spacing / 2; ink: root.ink }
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
    Tap { bar: root.bar; to: "battery"; hovers: root.hovers; across: root.across; side: root.spacing / 2; ink: root.ink }
  }
  Sign {
    visible: root.c.bell; name: Cfg.o.notif.dnd ? "notifications_off" : "notifications"; on: Notifs.count > 0; off: Cfg.o.notif.dnd
    Tap { bar: root.bar; to: "controls"; across: root.across; side: root.spacing / 2; ink: root.ink }
    Rectangle { visible: Notifs.count > 0 && !Cfg.o.notif.dnd; width: 7; height: 7; radius: 4; color: Theme.accent; anchors { right: parent.right; top: parent.top } }
  }
}
