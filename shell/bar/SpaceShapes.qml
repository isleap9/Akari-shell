import QtQuick
import Quickshell.Hyprland
import qs.core
import qs.ui
// Workspaces as Material shapes with their number in it, each followed by icons for its windows. A workspace always has the same
// shape. Empty ones are dots that take less room.
Item {
  id: root
  property var list: []
  property int current: 1
  property bool vertical: false
  property int cell: 32
  signal picked(int id)
  readonly property var wins: list.map((id) => (Hyprland.workspaces.values.find((w) => w.id === id)?.toplevels.values ?? []).slice(0, 5))
  readonly property int ic: Math.min(18, cell - 2)
  readonly property int slim: 18         // an empty one that isn't in use
  readonly property var pool: ["cookie7", "pentagon", "clover4", "gem", "sunny", "cookie6", "cookie9", "cookie4", "softburst", "oval"]
  readonly property var lens: wins.map((w, i) => i === now || w.length ? cell + (w.length ? w.length * (ic + 2) + 4 : 0) : slim)
  readonly property var starts: { const out = []; let at = 0; for (const l of lens) { out.push(at); at += l + 4 } return out }
  readonly property int now: Math.max(0, list.indexOf(current))
  readonly property real total: lens.reduce((a, b) => a + b + 4, -4)
  implicitWidth: vertical ? cell : total; implicitHeight: vertical ? total : cell
  Component.onCompleted: Hyprland.refreshToplevels()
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
      readonly property int id: root.list[index] ?? 1
      readonly property bool big: here || used
      // The number's place: the start of the slot, or all of a slim one.
      Item {
        id: spot
        width: root.vertical || slot.big ? root.cell : slot.width; height: !root.vertical || slot.big ? root.cell : slot.height
        Form {
          anchors.centerIn: parent
          size: root.cell; kind: slot.big ? root.pool[(slot.id - 1) % root.pool.length] : "circle"
          color: slot.here ? Theme.accent : slot.used ? Theme.secondC : Theme.line
          scale: slot.here ? 1 : slot.used ? 0.94 : 6 / root.cell
          Behavior on scale { Move { base: 435 } }
        }
        Txt { visible: slot.big; anchors.centerIn: parent; text: slot.id; font.pixelSize: Math.max(11, Math.round(root.cell * 0.44)); weight: Font.Bold; color: slot.here ? Theme.ink : Theme.secondInk }
      }
      Repeater {
        model: slot.own.length
        Icon {
          required property int index
          readonly property string app: slot.own[index]?.lastIpcObject?.class ?? ""
          readonly property real at: root.cell + 2 + index * (root.ic + 2)
          x: root.vertical ? (root.cell - root.ic) / 2 : at; y: root.vertical ? at : (root.cell - root.ic) / 2
          size: root.ic; name: Sys.symbolFor(app); on: slot.here; color: slot.here ? Theme.fg : Theme.dim
        }
      }
      MouseArea { anchors.fill: parent; anchors.margins: -2; cursorShape: Qt.PointingHandCursor; onClicked: root.picked(root.list[slot.index]) }
    }
  }
}
