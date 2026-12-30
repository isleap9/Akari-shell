import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Services.Mpris
import Quickshell.Services.SystemTray
import Quickshell.Services.UPower

// Bar widgets. To add one: write a component below, name it in `parts`,
// and list it in MODULES in Schema.js so Settings can offer it.
Item {
  id: root
  required property string name
  required property var bar                 // the Bar window: vertical, open(panel, item), hyprMonitor
  readonly property bool vertical: bar.vertical
  readonly property int t: Cfg.o.bar.size
  readonly property int cell: Math.min(t - 10, 44)   // height of a widget inside the bar
  readonly property int ic: Math.round(cell * 0.55)
  readonly property var parts: ({ launcher, workspaces, apps, title, clock, media, stats, tray, status, settings, session })
  readonly property bool vivid: Cfg.o.look.colorful
  readonly property bool shown: ld.item?.shown ?? true
  visible: shown
  implicitWidth: vertical ? t : ld.implicitWidth
  implicitHeight: vertical ? ld.implicitHeight : t
  Loader { id: ld; anchors.centerIn: parent; sourceComponent: root.parts[root.name] ?? null }

  // A clickable pill that lays its children out along the bar.
  component Pill: Rectangle {
    id: pill
    property string panel
    property bool shown: true
    property int pad: 10
    property color fill: "transparent"        // resting colour, and what sits on it
    property color rest: Theme.fg
    property bool shaped: false                // draws a Material shape instead of a pill
    readonly property bool hovered: ma.containsMouse
    readonly property bool active: panel && root.bar.panel === panel
    default property alias content: grid.data
    property alias spacing: grid.spacing
    signal clicked(var e)
    signal wheel(int dir)
    Component.onCompleted: if (panel) root.bar.homes[panel] = pill
    Component.onDestruction: if (panel && root.bar.homes[panel] === pill) delete root.bar.homes[panel]
    implicitWidth: root.vertical ? root.cell : Math.max(root.cell, grid.implicitWidth + pad * 2)
    implicitHeight: root.vertical ? Math.max(root.cell, grid.implicitHeight + pad * 2) : root.cell
    radius: Math.min(root.cell / 2, Cfg.o.bar.style === "full" ? Theme.inner : root.cell / 2)
    color: shaped ? "transparent" : active ? Theme.accent : fill
    readonly property color ink: active ? Theme.ink : rest
    MShape { visible: pill.shaped; anchors.fill: parent; color: pill.active ? Theme.accent : pill.fill; turn: pill.active ? 80 : ma.containsMouse ? 20 : 0; Behavior on turn { Move { base: 500 } } }
    scale: ma.pressed ? 0.94 : 1
    Behavior on scale { Move { base: 180 } }
    Behavior on color { ColorAnimation { duration: Theme.ms(180) } }
    Ripple { visible: !pill.shaped; area: ma; ink: pill.ink; radius: pill.radius }
    MouseArea {
      id: ma
      anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
      cursorShape: Qt.PointingHandCursor
      onClicked: (e) => { if (pill.panel && e.button === Qt.LeftButton) root.bar.toggle(pill.panel, pill); else pill.clicked(e) }
      onWheel: (e) => pill.wheel(e.angleDelta.y > 0 ? 1 : -1)
    }
    Grid {
      id: grid
      anchors.centerIn: parent
      columns: root.vertical ? 1 : 99
      spacing: 10
      horizontalItemAlignment: Grid.AlignHCenter; verticalItemAlignment: Grid.AlignVCenter
    }
  }

  Component { id: launcher; Pill { id: lp; panel: "launcher"; pad: 0; shaped: true; fill: root.vivid ? Theme.primaryC : Theme.secondC; rest: root.vivid ? Theme.primaryInk : Theme.secondInk; Icon { name: "grid_view"; size: root.ic; color: lp.ink; on: lp.active || lp.hovered } } }
  Component { id: settings; Pill { pad: 0; onClicked: root.bar.settings(); Icon { name: "settings"; size: root.ic } } }
  Component { id: session; Pill { panel: "session"; pad: 0; Icon { name: "power_settings_new"; size: root.ic; color: parent.parent.ink } } }

  Component {
    id: workspaces
    Pill {
      id: ws
      readonly property string kind: Cfg.o.bar.spaces
      readonly property var mon: root.bar.hyprMonitor
      readonly property int current: mon?.activeWorkspace?.id ?? 1
      readonly property var list: {
        const real = Hyprland.workspaces.values.filter((w) => w.id > 0 && (!mon || w.monitor === mon)), ids = real.map((w) => w.id)
        const taken = Hyprland.workspaces.values.filter((w) => mon && w.monitor && w.monitor !== mon).map((w) => w.id)
        for (let i = 1; ids.length < Cfg.o.bar.minSpaces && i < 40; i++) if (!ids.includes(i) && !taken.includes(i)) ids.push(i)
        return ids.sort((a, b) => a - b)
      }
      spacing: kind === "dots" ? 7 : 5
      fill: Theme.card; pad: kind === "dots" ? 13 : 6
      function go(id) { root.bar.dispatch("hl.dsp.focus({ workspace = " + JSON.stringify(String(id)) + " })", "workspace " + id) }
      onWheel: (d) => go(d > 0 ? "m-1" : "m+1")
      Repeater {
        model: ScriptModel { values: ws.list }
        Rectangle {
          id: one
          required property int modelData
          readonly property var real: Hyprland.workspaces.values.find((w) => w.id === modelData)
          readonly property bool here: modelData === ws.current
          readonly property bool used: (real?.toplevels.values.length ?? 0) > 0
          readonly property bool map: ws.kind === "maps"
          readonly property int d: ws.kind === "dots" ? 9 : root.cell - 12
          implicitWidth: map ? (root.vertical ? root.cell : d * 1.6) : here && ws.kind === "dots" && !root.vertical ? 28 : d
          implicitHeight: map ? (root.vertical ? root.cell / 1.6 : d) : here && ws.kind === "dots" && root.vertical ? 28 : d
          radius: map ? 7 : Math.min(width, height) / 2
          color: here ? Theme.accent : map ? Theme.ctl : ws.kind === "dots" ? (used ? Theme.dim : Theme.faint) : used ? Theme.ctl : "transparent"
          border.width: real?.urgent ? 2 : 0; border.color: Theme.bad
          Behavior on implicitWidth { Move { base: 340 } }
          Behavior on implicitHeight { Move { base: 340 } }
          Behavior on color { ColorAnimation { duration: Theme.ms(200) } }
          Txt { visible: ws.kind === "numbers"; anchors.centerIn: parent; text: one.modelData; step: -2; weight: Font.Bold; color: one.here ? Theme.ink : Theme.fg }
          Repeater {
            model: one.map && one.real ? one.real.toplevels.values : []
            Rectangle {
              required property var modelData
              readonly property var ipc: modelData.lastIpcObject
              readonly property real sx: (one.width - 4) / ((ws.mon?.width ?? 1920) / (ws.mon?.scale ?? 1))
              readonly property real sy: (one.height - 4) / ((ws.mon?.height ?? 1080) / (ws.mon?.scale ?? 1))
              visible: ipc?.at !== undefined
              x: visible ? 2 + (ipc.at[0] - (ws.mon?.x ?? 0)) * sx : 0; y: visible ? 2 + (ipc.at[1] - (ws.mon?.y ?? 0)) * sy : 0
              width: visible ? Math.max(3, ipc.size[0] * sx - 1) : 0; height: visible ? Math.max(3, ipc.size[1] * sy - 1) : 0
              radius: 2; color: one.here ? Theme.ink : Theme.dim
              Behavior on x { Move { base: 300 } }
              Behavior on y { Move { base: 300 } }
            }
          }
          MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: ws.go(one.modelData) }
        }
      }
    }
  }

  Component { id: apps; AppRow { vertical: root.vertical; size: root.cell - 8; running: true } }

  Component {
    id: title
    Pill {
      readonly property var win: ToplevelManager.activeToplevel
      shown: !root.vertical && !!win?.title
      onClicked: (e) => { if (e.button === Qt.MiddleButton) win?.close() }
      Txt { text: win?.title ?? ""; width: Math.min(implicitWidth, Cfg.o.bar.titleMax); step: -1; weight: Font.Medium }
    }
  }

  Component {
    id: clock
    Pill {
      id: ck
      panel: "calendar"; pad: 14; spacing: root.vertical ? 0 : 10
      SystemClock { id: time; precision: Cfg.o.bar.clock.includes("ss") ? SystemClock.Seconds : SystemClock.Minutes }
      Txt { visible: !root.vertical; text: Qt.formatDateTime(time.date, Cfg.o.bar.clock); color: ck.ink; weight: Font.Bold; font.features: ({ tnum: 1 }) }
      Txt { visible: !root.vertical && text; text: Cfg.o.bar.date ? Qt.formatDateTime(time.date, Cfg.o.bar.date) : ""; color: ck.active ? ck.ink : Theme.dim }
      Repeater {
        model: root.vertical ? Qt.formatDateTime(time.date, Cfg.o.bar.clock).split(/[: ]/) : []
        Txt { required property string modelData; required property int index; text: modelData; font.pixelSize: Math.round(root.cell * 0.56); lineHeight: 0.9; weight: Font.Bold; color: ck.active ? ck.ink : index === 1 ? Theme.accent : Theme.fg }
      }
    }
  }

  Component {
    id: media
    Pill {
      id: md
      readonly property var p: Media.player
      panel: "media"; shown: !!p; pad: 6; spacing: 8
      fill: root.vivid ? Theme.thirdC : Theme.card; rest: root.vivid ? Theme.thirdInk : Theme.fg
      onWheel: (d) => d > 0 ? p?.next() : p?.previous()
      ClippingRectangle {
        implicitWidth: root.cell - 12; implicitHeight: root.cell - 12; radius: width / 2; color: Theme.ctl
        Image { anchors.fill: parent; source: md.p?.trackArtUrl ?? ""; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(64, 64); asynchronous: true }
        Icon { anchors.centerIn: parent; visible: !md.p?.trackArtUrl; name: "music_note"; size: 18 }
      }
      Txt { visible: !root.vertical; text: md.p?.trackTitle ?? ""; width: Math.min(implicitWidth, 180); step: -1; weight: Font.Medium; color: md.ink }
    }
  }

  Component {
    id: stats
    Pill {
      fill: Theme.card; pad: 12
      onClicked: Sys.sh(Cfg.o.apps.terminal + " btop")
      Repeater {
        model: [["memory", Sys.cpu], ["memory_alt", Sys.mem]]
        Grid {
          required property var modelData
          columns: root.vertical ? 1 : 2; spacing: 4; horizontalItemAlignment: Grid.AlignHCenter; verticalItemAlignment: Grid.AlignVCenter
          readonly property color c: modelData[1] > 0.9 ? Theme.bad : modelData[1] > 0.75 ? Theme.warn : Theme.fg
          Icon { name: modelData[0]; size: root.ic - 2; color: parent.c }
          Txt { text: Math.round(modelData[1] * 100) + "%"; step: -2; weight: Font.Bold; color: parent.c }
        }
      }
    }
  }

  Component {
    id: tray
    Pill {
      id: tr
      shown: SystemTray.items.values.length > 0
      Repeater {
        model: SystemTray.items
        AppIcon {
          id: it
          required property var modelData
          size: root.ic; source: modelData.icon
          QsMenuOpener { menu: it.modelData.menu }     // keeps the menu loaded; some apps take seconds to send it
          MouseArea {
            anchors.fill: parent; anchors.margins: -4; acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton; cursorShape: Qt.PointingHandCursor
            onClicked: (e) => {
              const i = it.modelData
              // Many tray apps ignore a plain click, so any click opens the menu and the middle button goes to the app.
              if (e.button !== Qt.MiddleButton && i.hasMenu) root.bar.trayMenu(i, it)
              else i.activate()
            }
          }
        }
      }
    }
  }

  Component {
    id: status
    Pill {
      id: st
      panel: "controls"; pad: 12
      fill: root.vivid ? Theme.secondC : Theme.card; rest: root.vivid ? Theme.secondInk : Theme.fg
      onWheel: (d) => Sys.setVolume(Sys.volume + d * Cfg.o.sound.step / 100)
      readonly property var bat: UPower.displayDevice
      Txt { visible: Sys.layouts.length > 1; text: (Sys.layouts[Sys.layoutNow] ?? "").toUpperCase(); step: -2; weight: Font.Bold; color: st.ink }
      Icon { name: Net.icon; size: root.ic - 2; color: st.ink }
      Icon { visible: (Bluetooth.defaultAdapter?.enabled ?? false); name: Bluetooth.devices.values.some((d) => d.connected) ? "bluetooth_connected" : "bluetooth"; size: root.ic - 2; color: st.ink }
      Icon { name: Sys.volumeIcon; size: root.ic - 2; color: st.ink }
      Txt { visible: st.bat?.isLaptopBattery ?? false; text: Math.round((st.bat?.percentage ?? 0) * 100) + "%"; step: -2; weight: Font.Bold; color: st.ink }
      Icon {
        name: Cfg.o.notif.dnd ? "notifications_off" : "notifications"; size: root.ic - 2; color: st.ink; on: Notifs.count > 0
        Rectangle { visible: Notifs.count > 0 && !Cfg.o.notif.dnd; width: 7; height: 7; radius: 4; color: st.active ? Theme.ink : Theme.accent; anchors { right: parent.right; top: parent.top } }
      }
    }
  }
}
