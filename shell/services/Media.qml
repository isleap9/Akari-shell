pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Mpris

Singleton {
  // playerctld mirrors the active player, so it would show up as a second copy of it.
  readonly property var players: Mpris.players.values.filter((p) => p.dbusName !== "org.mpris.MediaPlayer2.playerctld")
  property var picked: null        // chosen by hand, until it goes away
  readonly property var player: (players.includes(picked) ? picked : null) ?? players.find((p) => p.isPlaying) ?? players[0] ?? null
  function cycle() { if (players.length) picked = players[(players.indexOf(player) + 1) % players.length] }
}
