import QtQuick
import qs.core
import qs.settings.pieces
import qs.ui
import "../../core/Schema.js" as Schema
// One widget of the bar editor. Drag it, or use the arrow keys; Delete takes it off the bar. A click or Enter opens its settings.
Item {
  id: chip
  required property Item board
  property string name
  property string lane
  property int place: 0
  readonly property var info: Schema.MODULES.find((m) => m[0] === name) ?? [name, name, "extension"]
  readonly property bool more: !!board.page(name)      // it has settings
  height: 40; z: cm.moved ? 9 : 0
  activeFocusOnTab: true
  Accessible.role: Accessible.ListItem; Accessible.name: info[1] + ", " + lane + (more ? ", has settings" : ""); Accessible.onPressAction: board.settings(name)
  Keys.onPressed: (e) => {
    const lanes = ["start", "center", "end"], at = lanes.indexOf(lane), to = e.key === Qt.Key_Left ? at - 1 : e.key === Qt.Key_Right ? at + 1 : at
    if ([Qt.Key_Return, Qt.Key_Enter, Qt.Key_Space].includes(e.key)) board.settings(name)
    else if (e.key === Qt.Key_Delete) board.put(name, "", 0)
    else if (e.key === Qt.Key_Up && place > 0) board.put(name, lane, place - 1)
    else if (e.key === Qt.Key_Down) board.put(name, lane, place + 1)
    else if (to !== at && lanes[to]) board.put(name, lanes[to], place)
    else return
    e.accepted = true
  }
  Rectangle {
    id: face
    width: chip.width; height: 40; radius: cm.moved ? 16 : 20
    color: cm.moved ? Theme.primaryC : Theme.secondC; scale: cm.moved ? 1.05 : 1
    readonly property color ink: cm.moved ? Theme.primaryInk : Theme.secondInk
    parent: cm.moved ? chip.board : chip
    Behavior on radius { Ease {} }
    Behavior on scale { Move { base: 300 } }
    SetWave { area: cm; ink: face.ink }
    Icon { id: sym; x: 14; anchors.verticalCenter: parent.verticalCenter; name: chip.info[2]; on: true; size: 20; color: face.ink }
    Say { anchors { left: sym.right; leftMargin: 8; right: chip.more ? gear.left : parent.right; rightMargin: chip.more ? 4 : 10; verticalCenter: parent.verticalCenter } text: chip.info[1]; color: face.ink }
    Icon { id: gear; visible: chip.more; anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } name: "settings"; size: 16; color: face.ink; opacity: cm.containsMouse ? 1 : 0.55 }
    SetFocus { on: chip.activeFocus; out: 2 }
    MouseArea {
      id: cm
      anchors.fill: parent; hoverEnabled: true; preventStealing: true; cursorShape: moved ? Qt.ClosedHandCursor : chip.more ? Qt.PointingHandCursor : Qt.OpenHandCursor
      property point grab
      property bool moved: false
      onPressed: (e) => { grab = Qt.point(e.x, e.y); moved = false }
      onPositionChanged: (e) => {
        if (!pressed) return
        const p = mapToItem(chip.board, e.x, e.y)
        if (!moved && Math.hypot(e.x - grab.x, e.y - grab.y) > 6) moved = true
        if (moved) { face.x = p.x - grab.x; face.y = p.y - grab.y; chip.board.aim(p.x, p.y) }
      }
      onReleased: { const b = chip.board, lane = b.over, at = b.slot, was = moved, n = chip.name; b.over = ""; moved = false; face.x = 0; face.y = 0; if (was) b.put(n, lane, at); else b.settings(n) }
      onCanceled: { chip.board.over = ""; moved = false; face.x = 0; face.y = 0 }
    }
  }
}
