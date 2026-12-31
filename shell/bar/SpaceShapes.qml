import QtQuick
import Quickshell.Hyprland
import qs.core
import qs.ui
// Workspaces as shapes: a dot when empty, a square when used, and a new Material shape for the one in use, each followed
// by icons for its windows. The marker stretches from the old one to the new one.
Item {
  id: root
  property var list: []
  property int current: 1
  property bool vertical: false
  property int cell: 32
  signal picked(int id)
  readonly property var wins: list.map((id) => (Hyprland.workspaces.values.find((w) => w.id === id)?.toplevels.values ?? []).slice(0, 5))
  readonly property var lens: wins.map((w) => cell + (w.length ? w.length * 20 + 2 : 0))
  readonly property var starts: { const out = []; let at = 0; for (const l of lens) { out.push(at); at += l + 4 } return out }
  readonly property int now: Math.max(0, list.indexOf(current))
  readonly property real total: lens.reduce((a, b) => a + b + 4, -4)
  implicitWidth: vertical ? cell : total; implicitHeight: vertical ? total : cell
  Component.onCompleted: { Hyprland.refreshToplevels(); mark() }
  onNowChanged: mark()
  onLensChanged: mark()
  function mark() {
    const a = starts[now] ?? 0, b = a + (lens[now] ?? cell), back = a < m.a
    if (a === aa.to && b === bb.to) return
    aa.stop(); bb.stop(); aa.to = a; bb.to = b
    aa.base = back ? 435 : 650; bb.base = back ? 650 : 435
    aa.start(); bb.start()
  }
  Rectangle {
    id: m
    property real a: 0
    property real b: root.cell
    Move { id: aa; target: m; property: "a" }
    Move { id: bb; target: m; property: "b" }
    x: root.vertical ? 0 : a; y: root.vertical ? a : 0
    width: root.vertical ? root.cell : Math.max(root.cell, b - a); height: root.vertical ? Math.max(root.cell, b - a) : root.cell; radius: root.cell / 2; color: Theme.accent
  }
  Repeater {
    model: root.list.length
    Item {
      id: slot
      required property int index
      readonly property bool here: index === root.now
      readonly property var own: root.wins[index] ?? []
      readonly property bool used: own.length > 0
      x: root.vertical ? 0 : root.starts[index] ?? 0; y: root.vertical ? root.starts[index] ?? 0 : 0
      width: root.vertical ? root.cell : root.lens[index] ?? root.cell; height: root.vertical ? root.lens[index] ?? root.cell : root.cell
      Behavior on x { Move { base: 435 } }
      Behavior on y { Move { base: 435 } }
      readonly property var pool: ["slanted", "oval", "pill", "triangle", "arrow", "diamond", "pentagon", "gem", "sunny", "cookie4", "cookie6", "cookie7", "cookie9", "clover4", "softburst"]
      onHereChanged: if (here) form.pick = pool[Math.floor(Math.random() * pool.length)]
      Form {
        id: form
        property string pick: "cookie9"
        size: root.cell; kind: slot.here ? pick : slot.used ? "square" : "circle"
        color: slot.here ? Theme.ink : slot.used ? Theme.fg : Theme.mix(Theme.faint, Theme.dim, 0.3)
        scale: slot.here ? 0.667 : slot.used ? 0.333 : 0.25
        Behavior on scale { Move { base: 435 } }
      }
      Repeater {
        model: slot.own.length
        Icon {
          required property int index
          readonly property string app: slot.own[index]?.lastIpcObject?.class ?? ""
          x: root.vertical ? (root.cell - 20) / 2 : root.cell - 2 + index * 20; y: root.vertical ? root.cell - 2 + index * 20 : (root.cell - 20) / 2
          size: 20; name: Sys.symbolFor(app); color: slot.here ? Theme.ink : Theme.dim
        }
      }
      MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.picked(root.list[slot.index]) }
    }
  }
}
