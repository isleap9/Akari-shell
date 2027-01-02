import QtQuick
import Quickshell.Hyprland
import qs.core
import "../core/Schema.js" as Schema
// Hot corners: resting the pointer in a corner of the screen does what the user chose for it, once for each visit.
// It lies on top of everything in the bar's window, but only watches, so what is underneath works as always.
Item {
  id: root
  required property var bar
  property string at: ""           // the corner the pointer is in, also a little way out of it
  property bool spent: false       // it has done its thing, or something was pressed there
  readonly property var does: ({ tl: Cfg.o.corners.tl, tr: Cfg.o.corners.tr, bl: Cfg.o.corners.bl, br: Cfg.o.corners.br })
  readonly property bool any: !!(does.tl || does.tr || does.bl || does.br)
  // The corner with something to do within `room` of this point.
  function near(x, y, room) {
    const v = y < room ? "t" : y >= height - room ? "b" : "", h = x < room ? "l" : x >= width - room ? "r" : "", c = v && h ? v + h : ""
    return does[c] ? c : ""
  }
  function track(on, x, y) {
    // Just past the thin frame the pointer is over a window and can't be seen from here, so being gone for a moment doesn't count.
    if (!on) { wait.stop(); if (at) gone.restart(); return }
    gone.stop()
    const c = any ? near(x, y, 48) : ""
    if (c !== at) { at = c; spent = false }
    if (!c || spent || bar.pulling || near(x, y, 2) !== c) { wait.stop(); return }
    if (!wait.running) wait.start()
  }
  Timer {
    id: wait
    interval: Cfg.o.corners.wait
    onTriggered: {
      root.spent = true
      if (root.bar.covered || Sys.game || Sys.locked || !root.does[root.at]) return
      Hyprland.dispatch(HyprConf.action(root.does[root.at]))
    }
  }
  Timer { id: gone; interval: 400; onTriggered: root.at = "" }
  PointHandler { enabled: root.at !== ""; acceptedButtons: Qt.AllButtons; onActiveChanged: if (active) { root.spent = true; wait.stop() } }
}
