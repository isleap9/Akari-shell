import QtQuick
import qs.core
import qs.settings.pieces
import qs.ui
import "../../core/Schema.js" as Schema
// A widget the bar doesn't have yet. Drag it onto a lane to add it; Enter adds it at the end.
Item {
  id: chip
  required property Item board
  property string name
  readonly property var info: Schema.MODULES.find((m) => m[0] === name) ?? [name, name, "extension"]
  implicitWidth: row.implicitWidth + 24
  implicitHeight: 38
  width: implicitWidth; height: implicitHeight
  activeFocusOnTab: true
  Accessible.role: Accessible.Button; Accessible.name: "Add " + info[1] + " to the bar"
  Accessible.onPressAction: board.put(name, "end", 99)
  Keys.onReturnPressed: board.put(name, "end", 99)
  Keys.onEnterPressed: board.put(name, "end", 99)
  Keys.onSpacePressed: board.put(name, "end", 99)
  Rectangle {
    id: face
    width: chip.width; height: chip.height; radius: cm.moved ? 16 : height / 2
    color: cm.moved ? Theme.primaryC : Theme.secondC; scale: cm.moved ? 1.05 : 1
    readonly property color ink: cm.moved ? Theme.primaryInk : Theme.secondInk
    parent: cm.moved ? chip.board : chip
    z: cm.moved ? 9 : 0
    Behavior on radius { Ease {} }
    Behavior on scale { Move { base: 300 } }
    SetWave { area: cm; ink: face.ink }
    Row {
      id: row
      anchors.centerIn: parent; spacing: 8
      Icon { name: "add"; on: true; size: 20; color: face.ink; anchors.verticalCenter: parent.verticalCenter }
      Say { text: chip.info[1]; color: face.ink; anchors.verticalCenter: parent.verticalCenter }
    }
    SetFocus { on: chip.activeFocus; out: 2 }
    MouseArea {
      id: cm
      anchors.fill: parent; hoverEnabled: true; preventStealing: true; cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
      property point grab
      property bool moved: false
      onPressed: (e) => { grab = Qt.point(e.x, e.y); moved = false }
      onPositionChanged: (e) => {
        if (!pressed) return
        const p = mapToItem(chip.board, e.x, e.y)
        if (!moved && Math.hypot(e.x - grab.x, e.y - grab.y) > 6) moved = true
        if (moved) { face.x = p.x - grab.x; face.y = p.y - grab.y; chip.board.aim(p.x, p.y) }
      }
      onReleased: {
        const b = chip.board, lane = b.over, at = b.slot, was = moved, n = chip.name
        b.over = ""; moved = false; face.x = 0; face.y = 0
        if (was && lane) b.put(n, lane, at)
      }
      onCanceled: { chip.board.over = ""; moved = false; face.x = 0; face.y = 0 }
    }
  }
}
