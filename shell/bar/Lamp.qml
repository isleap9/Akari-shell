import QtQuick
import Quickshell.Services.Notifications
import qs.core
import qs.services

// Lamplight: the bar's glow, which Liquid.qml and Formed.qml draw. It rests still and faint, brightens once for a notification,
// a new song or an opening panel, and settles again. `light` and `reach` are all the shaders need to know.
Item {
  id: root
  required property var bar
  readonly property bool on: Cfg.o.look.lamp !== "off" && !Sys.game && !bar.covered
  readonly property bool strong: Cfg.o.look.lamp === "bright"
  readonly property color warm: Theme.dark ? Theme.accent : Theme.all.inversePrimary
  property bool alarm: false
  property bool tune: false           // lit for a song: the light has the colour of its cover
  property real lit: 0                // 0 at rest, 1 at its brightest
  // Together with the shadow it stays under 0.3, or Hyprland blurs behind it.
  readonly property real most: strong ? 0.29 : 0.24
  readonly property real least: strong ? 0.18 : 0.11
  readonly property vector4d light: { const c = alarm ? Theme.bad : tune && Cover.all ? (Theme.dark ? Cover.accent : Qt.color(Cover.all.inversePrimary)) : warm; return Qt.vector4d(c.r, c.g, c.b, on ? least + (most - least) * lit : 0) }
  readonly property real shadow: on ? 0.4 * (1 - lit) : 1      // the shadow gives way to the light
  readonly property real reach: (strong ? 40 : 28) + (strong ? 60 : 44) * lit
  function shine(peak, bad, song) {
    if (!on || Sys.locked || bar.away || settle.running || (flare.running && alarm && !bad)) return
    alarm = bad; tune = !!song
    if (Cfg.o.motion.speed <= 0) return      // without animations it only rests
    up.to = Math.max(lit, peak); flare.restart()
  }
  onOnChanged: if (!on) { flare.stop(); lit = 0; alarm = false; tune = false }
  Timer { id: settle; interval: 3000; running: true }      // not for what is already there after login
  SequentialAnimation {
    id: flare
    NumberAnimation { id: up; target: root; property: "lit"; duration: Theme.ms(220); easing.type: Easing.OutCubic }
    NumberAnimation { target: root; property: "lit"; to: 0; duration: Theme.ms(1100); easing.type: Easing.InOutQuad }
    onFinished: { root.alarm = false; root.tune = false }
  }
  property int popups: 0
  Connections {
    target: Notifs
    function onPopupsChanged() {
      const n = Notifs.popups.length
      if (n > root.popups && (!Notifs.on || Notifs.on === root.bar.screen?.name)) root.shine(1, Notifs.popups[0]?.urgency === NotificationUrgency.Critical)
      root.popups = n
    }
  }
  readonly property string song: Media.player?.isPlaying ? Media.player.trackTitle ?? "" : ""
  property string heard: ""
  onSongChanged: if (song && song !== heard) { heard = song; wait.restart() }
  Timer { id: wait; interval: 700; onTriggered: root.shine(0.8, false, true) }      // until the cover's colours are known
  // The shape from the unlock animation arrives in the bar.
  Connections { target: Sys; function onLockedChanged() { if (!Sys.locked) home.restart() } }
  Timer { id: home; interval: Theme.ms(460); onTriggered: root.shine(1, false) }
  Connections { target: root.bar; function onPanelChanged() { if (root.bar.panel) root.shine(0.5, false) } }
}
