import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Wayland

// Pinned and running apps. Left click: open or focus. Middle: new window. Right: pin or unpin.
Grid {
  id: root
  property bool vertical: false
  property int size: 32
  property bool running: true
  readonly property bool shown: list.length > 0
  columns: vertical ? 1 : 99
  spacing: 6
  readonly property var list: {
    DesktopEntries.applications.values.length      // update once the apps have loaded
    const out = Cfg.o.dock.pinned.map((id) => ({ id: id, pinned: true, wins: [] }))
    for (const w of ToplevelManager.toplevels.values) {
      const id = DesktopEntries.heuristicLookup(w.appId)?.id ?? w.appId
      let a = out.find((x) => x.id === id)
      if (!a) { if (!running || !id) continue; out.push(a = { id: id, pinned: false, wins: [] }) }
      a.wins.push(w)
    }
    return out.filter((a) => a.wins.length || DesktopEntries.byId(a.id))
  }
  Repeater {
    model: ScriptModel { values: root.list; objectProp: "id" }
    Item {
      id: app
      required property var modelData
      readonly property var entry: DesktopEntries.byId(modelData.id)
      readonly property bool active: modelData.wins.some((w) => w.activated)
      implicitWidth: root.size + 6; implicitHeight: root.size + 6
      Rectangle { anchors.fill: parent; radius: width * 0.3; color: Theme.fg; opacity: app.active ? 0.14 : m.containsMouse ? 0.08 : 0; Behavior on opacity { NumberAnimation { duration: Theme.ms(140) } } }
      AppIcon {
        anchors.centerIn: parent; size: root.size - 4
        icon: app.entry?.icon ?? app.modelData.id
        scale: m.pressed ? 0.85 : m.containsMouse ? 1.1 : 1
        Behavior on scale { Move { base: 260 } }
      }
      Rectangle {
        visible: app.modelData.wins.length > 0
        property int l: app.active ? 14 : 5
        width: root.vertical ? 3 : l; height: root.vertical ? l : 3; radius: 2
        color: app.active ? Theme.accent : Theme.dim
        x: root.vertical ? -1 : (parent.width - width) / 2; y: root.vertical ? (parent.height - height) / 2 : parent.height - 2
        Behavior on l { Move { base: 240 } }
      }
      MouseArea {
        id: m
        anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: (e) => {
          const w = app.modelData.wins, pins = Cfg.o.dock.pinned, id = app.modelData.id
          if (e.button === Qt.RightButton) Cfg.set("dock.pinned", pins.includes(id) ? pins.filter((p) => p !== id) : pins.concat([id]))
          else if (e.button === Qt.MiddleButton || !w.length) app.entry?.execute()
          else w[(w.findIndex((x) => x.activated) + 1) % w.length].activate()
        }
      }
    }
  }
}
