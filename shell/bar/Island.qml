import QtQuick
import Quickshell
import Quickshell.Services.UPower
import qs.core
import qs.services
import qs.ui

// The live island: the time, with whatever is going on beside it. Volume, brightness, charging and
// layout changes take it over for a moment. Notifications open it (see Bar.qml and PanelContent.qml).
Along {
  id: root
  readonly property bool tall: bar.vertical
  vertical: tall; horizontalItemAlignment: Grid.AlignHCenter; verticalItemAlignment: Grid.AlignVCenter
  required property var bar
  required property int cell
  readonly property var c: Cfg.o.island
  readonly property var p: Media.player
  readonly property bool song: c.media && !!p && (p.isPlaying || root.held)
  property bool held: false                 // keeps a paused song around for a while
  Connections { target: root.p; ignoreUnknownSignals: true; function onIsPlayingChanged() { if (!root.p.isPlaying) { root.held = true; forget.restart() } } }
  Timer { id: forget; interval: 20000; onTriggered: root.held = false }

  // ---- short messages ----
  property var flash: null                  // { icon, text, v }
  readonly property bool busy: flash !== null
  function say(icon, text, v) { if (!settle.running && c.flash) { flash = { icon: icon, text: text, v: v ?? -1 }; back.restart() } }
  Timer { id: settle; interval: 2500; running: true }      // ignore the first readings after login
  Timer { id: back; interval: 1500; onTriggered: root.flash = null }
  Connections {
    target: Sys
    function onVolumeChanged() { root.say(Sys.volumeIcon, Math.round(Sys.volume * 100) + "%", Sys.volume / Sys.maxVolume) }
    function onMutedChanged() { root.say(Sys.volumeIcon, Sys.muted ? "Muted" : Math.round(Sys.volume * 100) + "%", Sys.muted ? 0 : Sys.volume / Sys.maxVolume) }
    function onLayoutNowChanged() { root.say("keyboard", (Sys.layouts[Sys.layoutNow] ?? "").toUpperCase()) }
    function onGameChanged() { root.say("sports_esports", Sys.game ? "Game mode on" : "Game mode off") }
  }
  Connections { target: Bright; function onShown(v) { root.say("brightness_medium", Math.round(v * 100) + "%", v) } }
  Connections { target: Cfg; function onChanged(k) { if (k === "notif.dnd") root.say(Cfg.o.notif.dnd ? "notifications_off" : "notifications", Cfg.o.notif.dnd ? "Quiet" : "Notifications on") } }
  Connections { target: UPower; function onOnBatteryChanged() { root.say(UPower.onBattery ? "battery_android_full" : "bolt", UPower.onBattery ? "On battery" : "Charging") } }

  component Part: Item {
    id: part
    property bool on: true
    default property alias content: inner.data
    property alias spacing: inner.spacing
    signal tapped(var e)
    signal wheel(int d)
    visible: on; opacity: on ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: Theme.ms(260) } }
    implicitWidth: inner.implicitWidth; implicitHeight: root.tall ? inner.implicitHeight : root.cell
    Row { id: inner; anchors.centerIn: parent; spacing: 8 }
    MouseArea { anchors.fill: parent; anchors.margins: -5; acceptedButtons: Qt.LeftButton | Qt.MiddleButton; cursorShape: Qt.PointingHandCursor; onClicked: (e) => part.tapped(e); onWheel: (e) => part.wheel(e.angleDelta.y > 0 ? 1 : -1) }
  }
  spacing: 14; leftPadding: tall ? 0 : 10; rightPadding: leftPadding; topPadding: tall ? 8 : 0; bottomPadding: topPadding
  Component.onCompleted: bar.homes.heart = root
  Component.onDestruction: if (bar?.homes.heart === root) delete bar.homes.heart
  SystemClock { id: time; precision: Cfg.o.bar.clock.includes("ss") ? SystemClock.Seconds : SystemClock.Minutes }

  Part {
    on: root.busy
    spacing: 12
    Icon { name: root.flash?.icon ?? ""; on: true; size: 22; color: Theme.accent; anchors.verticalCenter: parent.verticalCenter }
    Rectangle {
      visible: !root.tall && (root.flash?.v ?? -1) >= 0; width: 150; height: 10; radius: 5; color: Theme.secondC; anchors.verticalCenter: parent.verticalCenter
      Rectangle { height: 10; radius: 5; color: Theme.accent; width: Math.max(10, 150 * Math.min(1, root.flash?.v ?? 0)); Behavior on width { NumberAnimation { duration: Theme.ms(160); easing.type: Easing.OutCubic } } }
    }
    Txt { visible: !root.tall; text: root.flash?.text ?? ""; weight: Font.Bold; anchors.verticalCenter: parent.verticalCenter; width: (root.flash?.v ?? -1) >= 0 ? 44 : implicitWidth }
  }
  Part {
    on: Recorder.on && !root.busy
    onTapped: Recorder.stop()
    MShape { size: root.cell - 12; color: Theme.bad; Icon { anchors.centerIn: parent; name: "stop"; on: true; size: 16; color: Theme.badC } }
    Txt { visible: !root.tall; text: Recorder.time; weight: Font.Bold; color: Theme.bad; font.features: ({ tnum: 1 }); anchors.verticalCenter: parent.verticalCenter }
  }
  Part {
    on: root.song && !root.busy
    onTapped: (e) => { if (e.button === Qt.MiddleButton) root.p.togglePlaying(); else root.bar.toggle("media", root) }
    onWheel: (d) => d > 0 ? root.p.next() : root.p.previous()
    Tune { cell: root.cell; anchors.verticalCenter: parent.verticalCenter }
    Column {
      visible: !root.tall; anchors.verticalCenter: parent.verticalCenter
      readonly property bool both: root.cell >= 34 && !!root.p?.trackArtist      // a thin bar has room for one line
      Txt { text: root.p?.trackTitle ?? ""; width: Math.min(implicitWidth, root.c.wide); step: parent.both ? -2 : -1; weight: Font.DemiBold; height: parent.both ? 16 : implicitHeight }
      Txt { visible: parent.both; text: root.p?.trackArtist ?? ""; width: Math.min(implicitWidth, root.c.wide); step: -3; color: Theme.dim; height: 15 }
    }
  }
  Part {
    on: !root.busy
    spacing: 10
    onTapped: root.bar.dash("today", root)
    Txt { visible: root.tall; text: Qt.formatDateTime(time.date, Cfg.o.bar.clock.replace(":ss", "")).replace(/ ?[ap]m/i, "").replace(":", "\n"); step: 5; lineHeight: 0.92; weight: Font.Bold; horizontalAlignment: Text.AlignHCenter }
    Txt { visible: !root.tall; text: Qt.formatDateTime(time.date, Cfg.o.bar.clock); step: 3; weight: Font.Bold; font.features: ({ tnum: 1 }); anchors.verticalCenter: parent.verticalCenter }
    Txt { visible: !root.tall && text && !root.song && !Timers.on && !Reminders.next; text: Cfg.o.bar.date ? Qt.formatDateTime(time.date, Cfg.o.bar.date) : ""; color: Theme.dim; anchors.verticalCenter: parent.verticalCenter }
  }
  Part {
    on: Timers.on && !root.busy && root.c.timer
    onTapped: root.bar.toggle("controls", null)
    Ring { eased: false; size: Math.max(18, root.cell - 12); icon: Timers.rest ? "coffee" : "timer"; value: Timers.left / Timers.total; color: Theme.accent; track: Theme.faint; anchors.verticalCenter: parent.verticalCenter }
    Txt { visible: !root.tall; text: Math.floor(Timers.left / 60) + ":" + String(Timers.left % 60).padStart(2, "0"); weight: Font.Bold; width: 44; font.features: ({ tnum: 1 }); anchors.verticalCenter: parent.verticalCenter }
  }
  Part {
    on: !!Reminders.next && !root.busy
    spacing: 6
    onTapped: root.bar.toggle("controls", null)
    Icon { name: "notifications_active"; on: true; size: Math.round(root.cell * 0.46); color: Theme.accent; anchors.verticalCenter: parent.verticalCenter }
    Txt { visible: !root.tall; text: Reminders.next ? Reminders.next.text : ""; step: -1; weight: Font.Medium; width: Math.min(implicitWidth, 120); anchors.verticalCenter: parent.verticalCenter }
    Txt { visible: !root.tall; text: Reminders.next ? Reminders.stamp(Reminders.next.at) : ""; step: -2; color: Theme.dim; anchors.verticalCenter: parent.verticalCenter }
  }
}
