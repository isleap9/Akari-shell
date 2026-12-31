pragma Singleton
import QtQuick
import Quickshell
import qs.core
// Focus timer. Keeps running while the sidebar is closed and notifies you when time is up.
Singleton {
  id: root
  property bool on: false
  property bool rest: false
  readonly property int total: (rest ? Cfg.o.focus.rest : Cfg.o.focus.work) * 60
  property int left: total
  onTotalChanged: left = total
  function reset() { on = false; left = total }
  function flip() { rest = !rest; left = total }
  Timer {
    interval: 1000; repeat: true; running: root.on
    onTriggered: { if (root.left > 1) { root.left--; return } root.flip(); Sys.sh("notify-send -a Timer " + Sys.q(root.rest ? "Time for a break" : "Back to it") + " " + Sys.q(Cfg.o.focus[root.rest ? "rest" : "work"] + " minutes")) }
  }
}
