import QtQuick
import QtQuick.Controls.Basic
import qs.core
import qs.ui
// A row whose button swells into a panel. `body` is what the panel shows; it can call `row.close()`.
SetRow {
  id: root
  property Component body
  property real wide: 300
  property real tall: 340
  property alias opened: pop.visible
  function close() { pop.shut() }
  tap: true; onClicked: pop.open()
  Accessible.role: Accessible.ButtonMenu
  Undo { row: root }
  Item {
    id: spot
    implicitWidth: 29; implicitHeight: 29
    readonly property bool lit: root.hovered || pop.visible
    Rectangle { visible: !pop.visible; anchors { fill: parent; margins: spot.lit ? -4 : 0 } radius: 12; color: spot.lit ? Theme.secondC : Theme.ctl; Behavior on anchors.margins { Move { base: 440 } } Behavior on color { ColorAnimation { duration: Theme.ms(300) } } }
    Icon { anchors.centerIn: parent; z: 2; name: root.icon || "apps"; size: 24; color: Theme.dim }
    Popup {
      id: pop
      property real grow: 0
      property real drop: -16            // top of the panel, counted from the button
      function shut() { back.start(); to.stop() }
      readonly property real w: root.wide + 16
      readonly property real h: root.tall + 16
      padding: 0; margins: 0; focus: true; closePolicy: Popup.NoAutoClose; modal: true; dim: false
      x: 8 - w - 16; y: drop - 16; width: w + 16 + 29 + 16; height: h + 32
      onAboutToShow: { const at = spot.mapToItem(null, 0, 0).y, room = spot.Window.window?.height ?? 9999; drop = Math.max(12 - at, Math.min(-16, room - 12 - h - at)); back.stop(); grow = 0; to.start() }
      Move { id: to; target: pop; property: "grow"; to: 1; base: 440 }
      SequentialAnimation { id: back; Ease { target: pop; property: "grow"; to: 0 } ScriptAction { script: { pop.close(); root.quiet = true; root.forceActiveFocus() } } }
      background: MouseArea {
        onClicked: (e) => { if (!panel.contains(mapToItem(panel, e.x, e.y))) pop.shut() }
        Melt {
          anchors.fill: parent; fill: Theme.secondC
          readonly property real bx: pop.w + 8
          readonly property real by: 16 - pop.drop
          function mix(a, b) { return a + (b - a) * pop.grow }
          d0: Qt.vector4d(bx - 8, by - 8, bx + 29 + 8, by + 29 + 8)
          d1: Qt.vector4d(mix(bx, 16), mix(by, 16), mix(bx + 29, 16 + pop.w), mix(by + 29, 16 + pop.h))
        }
      }
      contentItem: FocusScope {
        focus: true
        Keys.onEscapePressed: pop.shut()
        Item {
          id: panel
          x: 16; y: 16; width: pop.w; height: pop.h; opacity: Math.max(0, Math.min(1, pop.grow * 1.6 - 0.6))
          Loader { anchors { fill: parent; margins: 8 } focus: true; active: pop.visible; sourceComponent: root.body }
        }
      }
      // A press outside closes it.
      MouseArea { parent: Overlay.overlay; visible: pop.visible; anchors.fill: parent; z: -1; onClicked: pop.shut(); onWheel: (e) => e.accepted = true }
    }
  }
}
