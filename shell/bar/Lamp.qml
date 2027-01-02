import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import qs.core
import qs.services

// Lamplight: the bar's glow, which Liquid.qml draws. It rests still and faint, brightens once for a notification,
// a new song or an opening panel, and settles again. `light` and `reach` are all the shaders need to know.
Item {
  id: root
  required property var bar
  readonly property bool on: Cfg.o.look.lamp !== "off" && !Sys.game && !bar.covered
  readonly property bool strong: Cfg.o.look.lamp === "bright"
  readonly property color warm: hour ? Qt.rgba(hour[1], hour[2], hour[3], 1) : Theme.dark ? Theme.accent : Theme.all.inversePrimary
  // Following the day (`look.lampDay`): [minute, red, green, blue, strength], between the two times around now.
  readonly property var hour: on && Cfg.o.look.lampDay ? at(clock.hours * 60 + clock.minutes) : null
  SystemClock { id: clock; precision: SystemClock.Minutes; enabled: root.on && Cfg.o.look.lampDay }
  // The sun's own times when the weather knows them.
  readonly property var sun: {
    const of = (t, other) => { const m = /^(\d\d):(\d\d)$/.exec(t ?? ""); return m ? m[1] * 60 + +m[2] : other }
    const d = Weather.ok ? Weather.days[0] : null, up = of(d?.rise, 420), down = of(d?.set, 1140)
    return up >= 60 && down - up >= 240 && down <= 1229 ? [up, down] : [420, 1140]
  }
  readonly property var tones: Theme.dark ? ["#c27b4e", "#ffb78c", "#fff2da", "#ffdca0", "#ff8a3c", "#f2743a"] : ["#a8683f", "#d98a5c", "#d8b46a", "#d9a24a", "#d9641c", "#b9501f"]
  function at(now) {
    const up = sun[0], down = sun[1], k = [[0, 0, 0.6], [up - 60, 0, 0.6], [up + 30, 1, 1.1], [(up + down) / 2, 2, 0.8], [down - 90, 3, 1], [down, 4, 1.6], [down + 90, 5, 1.2], [down + 210, 0, 0.6], [1440, 0, 0.6]]
    let i = 0
    while (i < k.length - 2 && k[i + 1][0] <= now) i++
    const a = k[i], b = k[i + 1], t = Math.max(0, Math.min(1, (now - a[0]) / Math.max(1, b[0] - a[0]))), p = Qt.color(tones[a[1]]), q = Qt.color(tones[b[1]]), mix = (x, y) => x + (y - x) * t
    return [now, mix(p.r, q.r), mix(p.g, q.g), mix(p.b, q.b), mix(a[2], b[2])]
  }
  property bool alarm: false
  // While music plays the light has the colour of its cover, and it fades back to its own when that stops.
  property real music: Media.player?.isPlaying && Cover.all ? 1 : 0
  Behavior on music { NumberAnimation { duration: Theme.ms(500) } }
  readonly property color tone: music > 0 && Cover.all ? Theme.mix(warm, Theme.dark ? Cover.accent : Qt.color(Cover.all.inversePrimary), music) : warm
  property real lit: 0                // 0 at rest, 1 at its brightest
  // Together with the shadow it stays under 0.3, or Hyprland blurs behind it.
  readonly property real most: strong ? 0.29 : 0.24
  readonly property real least: Math.min(most, (strong ? 0.18 : 0.11) * (hour?.[4] ?? 1))
  readonly property vector4d light: { const c = alarm ? Theme.bad : tone; return Qt.vector4d(c.r, c.g, c.b, on ? least + (most - least) * lit : 0) }
  readonly property real shadow: on ? 0.4 * (1 - lit) : 1      // the shadow gives way to the light
  readonly property real reach: (strong ? 40 : 28) + (strong ? 60 : 44) * lit
  function shine(peak, bad) {
    if (!on || Sys.locked || bar.away || settle.running || (flare.running && alarm && !bad)) return
    alarm = bad
    if (Cfg.o.motion.speed <= 0) return      // without animations it only rests
    up.to = Math.max(lit, peak); flare.restart()
  }
  onOnChanged: if (!on) { flare.stop(); lit = 0; alarm = false }
  Timer { id: settle; interval: 3000; running: true }      // not for what is already there after login
  SequentialAnimation {
    id: flare
    NumberAnimation { id: up; target: root; property: "lit"; duration: Theme.ms(220); easing.type: Easing.OutCubic }
    NumberAnimation { target: root; property: "lit"; to: 0; duration: Theme.ms(1100); easing.type: Easing.InOutQuad }
    onFinished: root.alarm = false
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
  Timer { id: wait; interval: 700; onTriggered: root.shine(0.8, false) }      // until the cover's colours are known
  // The shape from the unlock animation arrives in the bar.
  Connections { target: Sys; function onLockedChanged() { if (!Sys.locked) home.restart() } }
  Timer { id: home; interval: Theme.ms(460); onTriggered: root.shine(1, false) }
  Connections { target: root.bar; function onPanelChanged() { if (root.bar.panel) root.shine(0.5, false) } }
}
