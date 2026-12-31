pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Mpris

Singleton {
  readonly property var players: Mpris.players.values
  property var picked: null        // chosen by hand, until it goes away
  readonly property var player: (players.includes(picked) ? picked : null) ?? players.find((p) => p.isPlaying) ?? players[0] ?? null
  function cycle() { if (players.length) picked = players[(players.indexOf(player) + 1) % players.length] }
}
