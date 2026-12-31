import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import qs.core
import qs.ui
// Rows you drag into order, with a bin on each. values: [{ label, hint, app }]. From the keyboard: Ctrl with up or down moves, Delete removes.
Item {
  id: root
  property var values: []
  property bool first: true
  property bool last: false
  signal moved(int from, int to)
  signal removed(int index)
  readonly property int tall: 58
  property var order: []               // which row is in each place while you drag
  property bool still: false           // no sliding while the finished order is taken over
  property int refocus: -1
  onValuesChanged: { still = true; order = values.map((v, i) => i); Qt.callLater(() => { still = false; if (refocus >= 0) rep.itemAt(refocus)?.forceActiveFocus(); refocus = -1 }) }
  Component.onCompleted: order = values.map((v, i) => i)
  function hop(i, by) { const to = i + by; if (to < 0 || to >= values.length) return; refocus = to; moved(i, to) }
  Layout.fillWidth: true
  implicitHeight: Math.max(0, values.length * (tall + 2) - 2)
  Repeater {
    id: rep
    model: root.values.length
    Item {
      id: it
      required property int index
      readonly property var d: root.values[index] ?? ({})
      readonly property int at: Math.max(0, root.order.indexOf(index))
      readonly property bool held: dm.pressed && dm.on
      width: root.width; height: root.tall; z: held || back.running ? 2 : 0
      y: at * (root.tall + 2)
      Behavior on y { enabled: !root.still; Move { base: 440 } }
      activeFocusOnTab: true
      Accessible.role: Accessible.ListItem; Accessible.name: (d.label ?? "") + ", " + (index + 1) + " of " + root.values.length
      Keys.onPressed: (e) => {
        if (e.key === Qt.Key_Delete) { root.removed(index); e.accepted = true }
        else if (e.modifiers & Qt.ControlModifier && (e.key === Qt.Key_Up || e.key === Qt.Key_Down)) { root.hop(index, e.key === Qt.Key_Up ? -1 : 1); e.accepted = true }
      }
      Rectangle { anchors.fill: parent; color: Theme.accent; opacity: it.held ? 0.1 : 0; topLeftRadius: face.topLeftRadius; topRightRadius: topLeftRadius; bottomLeftRadius: face.bottomLeftRadius; bottomRightRadius: bottomLeftRadius }
      Rectangle {
        id: face
        readonly property color ink: it.held ? Theme.primaryInk : Theme.fg
        width: parent.width; height: parent.height
        color: it.held ? Theme.primaryC : Theme.card
        topLeftRadius: it.held ? 16 : root.first && it.at === 0 ? Theme.radius : 4; topRightRadius: topLeftRadius
        bottomLeftRadius: it.held ? 16 : root.last && it.at === root.values.length - 1 ? Theme.radius : 4; bottomRightRadius: bottomLeftRadius
        Behavior on topLeftRadius { Ease { slow: true } }
        Behavior on bottomLeftRadius { Ease { slow: true } }
        RectangularShadow { anchors.fill: parent; z: -1; visible: it.held; radius: 16; blur: 16; offset.y: 4; color: Theme.tint(Qt.color("black"), 0.35) }
        NumberAnimation { id: back; target: face; properties: "x,y"; to: 0; duration: Theme.ms(400); easing.type: Easing.OutCubic }
        SetWave { area: dm }
        MouseArea {
          id: dm
          anchors.fill: parent; hoverEnabled: true; preventStealing: true; cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
          property bool on: false
          property point grab
          function damp(v, most) { return v / (1 + Math.abs(v) / most) }
          onPressed: (e) => { back.stop(); grab = mapToItem(root, e.x, e.y); on = true }
          onPositionChanged: (e) => {
            if (!pressed) return
            const p = mapToItem(root, e.x, e.y), top = it.index * (root.tall + 2) + p.y - grab.y, max = root.implicitHeight - root.tall
            const want = top < 0 ? damp(top, 28) : top > max ? max + damp(top - max, 28) : top
            face.x = damp(p.x - grab.x, 48); face.y = want - it.y
            const slot = Math.max(0, Math.min(root.values.length - 1, Math.round(want / (root.tall + 2))))
            if (slot !== it.at) { const o = root.order.filter((v) => v !== it.index); o.splice(slot, 0, it.index); root.order = o; face.y = want - it.y }
          }
          onReleased: { on = false; back.restart(); if (it.at !== it.index) root.moved(it.index, it.at) }
          onCanceled: { on = false; back.restart() }
        }
        RowLayout {
          anchors { fill: parent; leftMargin: 20; rightMargin: 16 }
          spacing: 12
          Icon { name: "drag_indicator"; size: 24; color: it.held ? face.ink : Theme.dim }
          AppIcon { visible: !!it.d.app; icon: it.d.app ?? ""; size: 28 }
          ColumnLayout {
            Layout.fillWidth: true; spacing: 0
            Say { Layout.fillWidth: true; text: it.d.label ?? ""; color: face.ink }
            Say { Layout.fillWidth: true; visible: text; text: it.d.hint ?? ""; pt: 11; color: Theme.line }
          }
          SetTap { icon: "delete"; label: "Remove " + (it.d.label ?? ""); tone: "text"; ink: Theme.bad; pad: 4; toggle: true; onClicked: root.removed(it.index) }
        }
        SetFocus { on: it.activeFocus }
      }
    }
  }
}
