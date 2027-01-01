import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.ui

// The dock on a screen without a bar. Everywhere else it is a drawer of the frame (`apps` in Bar.qml).
PanelWindow {
  id: win
  readonly property var c: Cfg.o.dock
  readonly property bool vertical: c.edge === "left" || c.edge === "right"
  readonly property bool out: !c.hide || hover.hovered || wait.running
  readonly property int pad: 7
  WlrLayershell.namespace: "akari-dock"
  WlrLayershell.layer: WlrLayer.Top
  anchors { top: c.edge === "top"; bottom: c.edge === "bottom"; left: c.edge === "left"; right: c.edge === "right" }
  implicitWidth: box.width + (vertical ? Theme.gap * 2 : 0)
  implicitHeight: box.height + (vertical ? 0 : Theme.gap * 2)
  exclusionMode: c.hide ? ExclusionMode.Ignore : ExclusionMode.Normal
  exclusiveZone: c.hide ? 0 : (vertical ? box.width : box.height) + Theme.gap
  color: "transparent"
  mask: Region { item: win.out ? catcher : sill }
  Item { id: catcher; anchors.fill: parent }
  Item {
    id: sill
    width: win.vertical ? 4 : parent.width; height: win.vertical ? parent.height : 4
    x: win.c.edge === "right" ? parent.width - 4 : 0; y: win.c.edge === "bottom" ? parent.height - 4 : 0
  }
  Timer { id: wait; interval: 450 }
  HoverHandler { id: hover; onHoveredChanged: if (!hovered) wait.restart() }
  Rectangle {
    id: box
    width: row.implicitWidth + win.pad * 2; height: row.implicitHeight + win.pad * 2
    radius: Math.min(Theme.radius, Math.min(width, height) / 2.4)
    color: Theme.glass
    readonly property real off: win.out ? Theme.gap : -(win.vertical ? width : height)
    property real pos: off
    Behavior on pos { Move { base: 380 } }
    x: win.c.edge === "left" ? pos : win.c.edge === "right" ? win.width - width - pos : 0
    y: win.c.edge === "top" ? pos : win.c.edge === "bottom" ? win.height - height - pos : 0
    AppRow { id: row; anchors.centerIn: parent; vertical: win.vertical; size: win.c.size; running: win.c.running }
  }
}
