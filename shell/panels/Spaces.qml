import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.ui

// The overview: the workspaces you're using, big enough to read, and one empty one to start something new.
// Click to go there, drag a window onto another workspace to move it, middle click a window to close it.
Item {
  id: root
  required property var bar
  readonly property var mon: bar.hyprMonitor
  readonly property int current: mon?.activeWorkspace?.id ?? 1
  readonly property var ids: {
    const all = Hyprland.workspaces.values.filter((w) => w.id > 0), taken = all.map((w) => w.id)
    const mine = all.filter((w) => (!mon || w.monitor === mon) && (w.id === current || w.toplevels.values.length > 0)).map((w) => w.id)
    if (!mine.includes(current)) mine.push(current)
    let free = 1
    while (taken.includes(free) || mine.includes(free)) free++
    return mine.sort((a, b) => a - b).concat([free])
  }
  readonly property int columns: bar.vertical ? 2 : Math.min(ids.length, ids.length > 8 ? 5 : 4)
  readonly property int lines: Math.ceil(ids.length / columns)
  readonly property real shape: { const w = mon?.width || bar.screen.width, h = mon?.height || bar.screen.height; return Math.max(0.4, Math.min(0.75, h / w)) }
  readonly property int cell: Math.round(Math.min(340, (bar.spare - 32) / columns - gap, (bar.height * 0.6 / lines - gap) / shape))      // width of one workspace
  readonly property int cellH: Math.round(cell * shape)
  readonly property int gap: 12
  property int over: -1
  implicitWidth: columns * (cell + gap) - gap
  implicitHeight: lines * (cellH + gap) - gap
  Component.onCompleted: Hyprland.refreshToplevels()
  function go(id) { bar.close(); bar.dispatch("hl.dsp.focus({ workspace = \"" + id + "\" })", "workspace " + id) }
  function slotX(id) { return (Math.max(0, ids.indexOf(id)) % columns) * (cell + gap) }
  function slotY(id) { return Math.floor(Math.max(0, ids.indexOf(id)) / columns) * (cellH + gap) }
  function at(x, y) { const c = Math.floor(x / (cell + gap)), r = Math.floor(y / (cellH + gap)); return c < 0 || r < 0 || c >= columns ? -1 : ids[r * columns + c] ?? -1 }

  Repeater {
    model: root.ids
    Rectangle {
      id: sp
      required property int modelData
      required property int index
      readonly property int ws: modelData
      readonly property bool fresh: index === root.ids.length - 1
      x: root.slotX(ws); y: root.slotY(ws); width: root.cell; height: root.cellH
      radius: 22; color: root.over === ws ? Theme.primaryC : sm.containsMouse ? Theme.high : Theme.card
      Behavior on color { ColorAnimation { duration: Theme.ms(140) } }
      MShape { visible: sp.fresh; anchors.centerIn: parent; size: Math.min(84, root.cellH * 0.5); color: Theme.secondC; turn: sm.containsMouse || root.over === sp.ws ? 60 : 0; Behavior on turn { Move { base: 500 } } Icon { anchors.centerIn: parent; name: "add"; size: 30; color: Theme.secondInk } }
      Txt { visible: !sp.fresh; anchors.centerIn: parent; text: sp.ws; font.pixelSize: Math.round(root.cellH * 0.36); weight: Font.DemiBold; color: Theme.dim; opacity: 0.3 }
      MouseArea { id: sm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.go(sp.ws) }
    }
  }
  Repeater {
    model: ScriptModel { values: Hyprland.toplevels.values.filter((t) => t.workspace && root.ids.includes(t.workspace.id)) }
    Item {
      id: tw
      required property var modelData
      readonly property var ipc: modelData.lastIpcObject
      readonly property int ws: modelData.workspace?.id ?? 1
      readonly property var m: modelData.monitor ?? root.mon
      readonly property real mw: (m?.width ?? 1920) / (m?.scale ?? 1)
      readonly property real mh: (m?.height ?? 1080) / (m?.scale ?? 1)
      readonly property real k: Math.min(root.cell / mw, root.cellH / mh)
      readonly property bool known: ipc?.at !== undefined
      readonly property real hx: known ? root.slotX(ws) + Math.max(0, Math.min(root.cell - width, (ipc.at[0] - (m?.x ?? 0)) * k)) : 0
      readonly property real hy: known ? root.slotY(ws) + Math.max(0, Math.min(root.cellH - height, (ipc.at[1] - (m?.y ?? 0)) * k)) : 0
      visible: known
      width: known ? Math.max(26, Math.min(root.cell, ipc.size[0] * k)) : 0; height: known ? Math.max(26, Math.min(root.cellH, ipc.size[1] * k)) : 0
      z: wm.held ? 5 : ipc?.floating ? 2 : 1
      Binding on x { when: !wm.held; value: tw.hx }
      Binding on y { when: !wm.held; value: tw.hy }
      scale: wm.held ? 0.92 : 1
      Behavior on scale { Move { base: 200 } }
      Rectangle { anchors.fill: parent; radius: 16; color: wm.containsMouse || wm.held ? Theme.primaryC : Theme.secondC; border.width: 1; border.color: Theme.faint }
      ScreencopyView { id: shot; anchors.fill: parent; anchors.margins: 2; captureSource: tw.modelData.wayland ?? null; live: false; visible: hasContent; opacity: wm.containsMouse ? 0.75 : 1 }
      AppIcon { anchors.centerIn: parent; size: Math.max(18, Math.min(40, Math.min(parent.width, parent.height) * 0.42)); icon: Sys.iconFor(tw.ipc?.class) }
      MouseArea {
        id: wm
        property bool held: false
        property point grab
        anchors.fill: parent; hoverEnabled: true; preventStealing: true; acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        cursorShape: held ? Qt.ClosedHandCursor : Qt.PointingHandCursor
        onPressed: (e) => grab = Qt.point(e.x, e.y)
        onPositionChanged: (e) => {
          if (!pressed) return
          if (!held && Math.hypot(e.x - grab.x, e.y - grab.y) > 8) held = true
          if (!held) return
          const p = mapToItem(root, e.x, e.y)
          tw.x = p.x - grab.x; tw.y = p.y - grab.y; root.over = root.at(p.x, p.y)
        }
        onReleased: (e) => {
          const to = root.over, was = held, a = "address:0x" + tw.modelData.address
          held = false; root.over = -1
          if (e.button === Qt.MiddleButton) { tw.modelData.wayland?.close(); return }
          if (was) { if (to > 0 && to !== tw.ws) root.bar.dispatch("hl.dsp.window.move({ window = \"" + a + "\", workspace = \"" + to + "\", follow = false })", "movetoworkspacesilent " + to + "," + a); return }
          root.bar.close(); root.bar.dispatch("hl.dsp.focus({ window = \"" + a + "\" })", "focuswindow " + a)
        }
      }
    }
  }
  Rectangle {
    x: root.slotX(root.current) - 2; y: root.slotY(root.current) - 2; z: 4
    width: root.cell + 4; height: root.cellH + 4; radius: 24; color: "transparent"; border.width: 3; border.color: Theme.accent
    Behavior on x { Move { base: 320 } }
    Behavior on y { Move { base: 320 } }
  }
}
