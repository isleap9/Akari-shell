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
  property bool plain: false             // on a filled pill everything has its ink
  readonly property var c: Cfg.o.status
  readonly property bool hovers: Cfg.o.drawers.statusHover
  readonly property var bat: UPower.displayDevice
  readonly property bool portable: bat?.isLaptopBattery ?? false
  readonly property var mic: Sys.mic?.audio ?? null
  vertical: bar.vertical
  spacing: 6
  horizontalItemAlignment: Grid.AlignHCenter; verticalItemAlignment: Grid.AlignVCenter

  component Sign: Icon { size: root.size; color: root.ink }
  // An icon that is only there while something is on.
  component Latch: Item {
    id: lk
    property bool on: false
    property alias name: sym.name
    property alias color: sym.color
    property string to: "locks"
    property bool opens: false           // a click opens its own panel
    property real room: on ? 1 : 0
    Behavior on room { NumberAnimation { duration: Theme.ms(300); easing.type: Easing.OutCubic } }
    visible: room > 0
    implicitWidth: root.vertical ? root.size : root.size * room; implicitHeight: root.vertical ? root.size * room : root.size
    Sign { id: sym; anchors.centerIn: parent; on: true; opacity: lk.room; scale: 0.5 + lk.room / 2 }
    Spot { bar: root.bar; to: lk.to; active: root.hovers && lk.on }
    MouseArea { anchors { fill: parent; margins: -4 } enabled: lk.opens; visible: lk.opens; cursorShape: Qt.PointingHandCursor; onClicked: root.bar.toggle(lk.to, lk) }
  }
  // Tells a service that its icon is wanted.
  component Wants: QtObject {
    property var of
    property bool on
    property bool counted: false
    function count() { if (on === counted) return; counted = on; of.users += on ? 1 : -1 }
    onOnChanged: if (of) count()
    Component.onCompleted: count()
    Component.onDestruction: if (counted) of.users--
  }
  readonly property list<QtObject> wants: [Wants { of: Locks; on: root.c.locks }, Wants { of: InUse; on: root.c.inUse }, Wants { of: Downloads; on: root.c.down }]

  Latch { name: Sys.mic?.audio?.muted ? "mic_off" : "mic"; to: "inuse"; opens: true; on: root.c.inUse && InUse.mic && !(root.c.mic && root.mic); color: root.plain ? root.ink : Theme.warn }
  Latch { name: "videocam"; to: "inuse"; opens: true; on: root.c.inUse && InUse.cam; color: root.plain ? root.ink : Theme.warn }
  Latch { name: Downloads.busy ? "downloading" : "download_done"; to: "downloads"; opens: true; on: root.c.down && (Downloads.busy || Downloads.done.length > 0); color: root.plain ? root.ink : Theme.accent }
  Latch { name: "keyboard_capslock"; on: root.c.locks && Locks.caps }
  Sign { visible: root.c.sound; name: Sys.muted ? "no_sound" : Sys.volume >= 0.5 ? "volume_up" : Sys.volume > 0 ? "volume_down" : "volume_mute"; on: true; Spot { bar: root.bar; to: "sound"; active: root.hovers } }
  Sign { visible: root.c.mic && !!root.mic; name: root.mic && !root.mic.muted && root.mic.volume > 0 ? "mic" : "mic_off"; on: true; color: InUse.mic && !root.plain ? Theme.warn : root.ink; Spot { bar: root.bar; to: InUse.mic ? "inuse" : "sound"; active: root.hovers } }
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
