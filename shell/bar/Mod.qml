import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Services.SystemTray
import Quickshell.Services.UPower
import qs.ai
import qs.core
import qs.services
import qs.ui

// Bar widgets. To add one: write a component below, name it in `parts`,
// and list it in MODULES in Schema.js so Settings can offer it.
Item {
  id: root
  required property string name
  required property var bar                 // the Bar window: vertical, open(panel, item), hyprMonitor
  readonly property bool vertical: bar.vertical
  readonly property int t: Cfg.o.bar.size
  readonly property int cell: Math.max(26, Math.min(t - 20, 44))   // height of a widget inside the bar
  readonly property int ic: Math.max(16, Math.round(cell * 0.5))
  readonly property int pd: Math.round(cell * 0.3)        // from a pill's end to what is in it
  // ---- what lies behind the widgets (`bar.pills`) ----
  readonly property string look: Cfg.o.bar.pills
  readonly property var main: ["launcher", "workspaces", "clock", "media", "island", "shelf"]      // those with a pill in the mixed look
  readonly property var own: ({ launcher: Cfg.o.launcher.background, clock: Cfg.o.bar.clockBg, tray: Cfg.o.tray.background, status: Cfg.o.status.background, session: Cfg.o.bar.powerBg, updates: Cfg.o.bar.updatesBg || Updates.count > 0, title: false, weather: false, command: false, island: false })
  readonly property bool plate: look === "tonal" || look === "mixed" && main.includes(name) || look === "own" && (own[name] ?? true)
  readonly property color skin: plate ? Theme.ctl : "transparent"
  // Without pills a thin line parts the groups: what to read, what to press, the time and power.
  property var before: null                // the widget in front of this one, set by the bar
  readonly property var kinds: ({ usage: 1, stats: 1, weather: 1, command: 1, tray: 2, status: 2, utils: 2, updates: 2, settings: 2, mirror: 2, ai: 2, apps: 3, title: 4, clock: 5, session: 5, launcher: 6, workspaces: 6, media: 7, shelf: 7, island: 8 })
  readonly property bool parted: look !== "own" && !plate && !!before && !before.plate && kinds[before.name] !== kinds[name]
  readonly property int lead: parted && shown ? 9 : 0
  readonly property var parts: ({ launcher, workspaces, apps, title, clock, media, stats, tray, status, settings, session, utils, weather, updates, command, island, shelf, mirror, ai, usage })
  readonly property bool vivid: Cfg.o.look.colorful
  readonly property bool shown: ld.item?.shown ?? true
  visible: shown
  implicitWidth: vertical ? t : ld.implicitWidth + lead
  implicitHeight: vertical ? ld.implicitHeight + lead : t
  Rectangle {
    visible: root.lead > 0; color: Theme.faint; radius: 1
    width: root.vertical ? root.cell / 2 : 1; height: root.vertical ? 1 : root.cell / 2
    x: root.vertical ? (root.width - width) / 2 : 0; y: root.vertical ? 0 : (root.height - height) / 2
  }
  Loader { id: ld; anchors.centerIn: parent; anchors.horizontalCenterOffset: root.vertical ? 0 : root.lead / 2; anchors.verticalCenterOffset: root.vertical ? root.lead / 2 : 0; sourceComponent: root.parts[root.name] ?? null }

  // A clickable pill that lays its children out along the bar.
  component Pill: Rectangle {
    id: pill
    property string panel
    property bool shown: true
    property int pad: root.plate ? root.pd : Math.round(root.pd * 0.7)
    property color fill: root.skin            // resting colour, and what sits on it
    property color rest: Theme.fg
    readonly property bool hovered: ma.containsMouse
    property bool active: panel && root.bar.panel === panel
    default property alias content: grid.data
    property alias spacing: grid.spacing
    signal clicked(var e)
    signal wheel(int dir)
    property bool scrolls: false               // does something of its own when scrolled on, instead of changing the volume or brightness
    Component.onCompleted: if (panel) root.bar.homes[panel] = pill
    Component.onDestruction: if (panel && root.bar.homes[panel] === pill) delete root.bar.homes[panel]
    implicitWidth: root.vertical ? root.cell : Math.max(root.cell, grid.implicitWidth + pad * 2)
    implicitHeight: root.vertical ? Math.max(root.cell, grid.implicitHeight + pad * 2) : root.cell
    radius: root.cell / 2
    color: active ? Theme.accent : fill
    readonly property color ink: active ? Theme.ink : rest
    scale: ma.pressed ? 0.94 : 1
    Behavior on scale { Move { base: 180 } }
    Behavior on color { ColorAnimation { duration: Theme.ms(180) } }
    Ripple { area: ma; ink: pill.ink; radius: pill.radius }
    MouseArea {
      id: ma
      anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
      cursorShape: Qt.PointingHandCursor
      onClicked: (e) => { if (pill.panel && e.button === Qt.LeftButton) root.bar.toggle(pill.panel, pill); else pill.clicked(e) }
      onWheel: (e) => { const d = e.angleDelta.y > 0 ? 1 : -1; if (!pill.scrolls) { const p = mapToItem(null, e.x, e.y); root.bar.scroll(root.vertical ? p.y : p.x, d) } else pill.wheel(d) }
    }
    Along {
      id: grid
      anchors.centerIn: parent
      vertical: root.vertical
      spacing: 10
      horizontalItemAlignment: Grid.AlignHCenter; verticalItemAlignment: Grid.AlignVCenter
    }
  }

  Component {
    id: launcher
    Pill {
      id: lp
      panel: "launcher"; pad: 0
      fill: root.plate ? Theme.primaryC : "transparent"
      rest: Cfg.o.launcher.recolour ? Theme.accent : root.plate ? Theme.primaryInk : Theme.fg
      Icon { visible: !!Cfg.o.launcher.icon; name: Cfg.o.launcher.icon; on: true; size: root.ic; color: lp.ink }
      ArchLogo { visible: !Cfg.o.launcher.icon; size: root.ic; color: lp.ink }
    }
  }
  Component { id: settings; Pill { id: sg; pad: 0; onClicked: root.bar.settings(); Icon { name: "settings"; size: root.ic; color: sg.ink } } }
  // Quiet until you point at it.
  Component {
    id: session
    Pill {
      id: pw
      panel: "session"; pad: 0
      fill: hovered ? Theme.badC : root.skin; rest: hovered ? Theme.badInk : Theme[Cfg.o.bar.powerColor] ?? Theme.dim
      Icon { name: "power_settings_new"; size: root.ic; color: pw.ink }
    }
  }

  Component {
    id: workspaces
    Pill {
      id: ws
      readonly property string kind: Cfg.o.bar.spaces
      readonly property bool slotted: kind === "icons" || kind === "symbols"
      readonly property bool shapes: kind === "shapes"
      readonly property var mon: root.bar.hyprMonitor
      onSlottedChanged: if (slotted) Hyprland.refreshToplevels()      // the slots need to know each window's app
      readonly property int current: mon?.activeWorkspace?.id ?? 1
      readonly property var list: {
        const real = Hyprland.workspaces.values.filter((w) => w.id > 0 && (!mon || w.monitor === mon)), ids = real.map((w) => w.id)
        const taken = Hyprland.workspaces.values.filter((w) => mon && w.monitor && w.monitor !== mon).map((w) => w.id)
        for (let i = 1; ids.length < Cfg.o.bar.minSpaces && i < 40; i++) if (!ids.includes(i) && !taken.includes(i)) ids.push(i)
        return ids.sort((a, b) => a - b)
      }
      spacing: kind === "dots" ? 7 : 5
      scrolls: true; pad: kind === "dots" ? root.pd : slotted || shapes ? 4 : 6
      function go(id) { root.bar.dispatch("hl.dsp.focus({ workspace = " + JSON.stringify(String(id)) + " })", "workspace " + id) }
      onWheel: (d) => go(d > 0 ? "m-1" : "m+1")
      Loader { active: ws.shapes; visible: active; sourceComponent: SpaceShapes { list: ws.list; current: ws.current; vertical: root.vertical; cell: Math.max(20, root.cell - 8); onPicked: (id) => ws.go(id) } }
      // App icons or symbols: the marker stretches as it moves, and used workspaces share a background behind app icons.
      Item {
        id: slots
        visible: ws.slotted
        readonly property int s: root.cell - 8
        readonly property int now: Math.max(0, ws.list.indexOf(ws.current))
        readonly property var used: ws.list.map((id) => (Hyprland.workspaces.values.find((w) => w.id === id)?.toplevels.values.length ?? 0) > 0)
        implicitWidth: visible ? (root.vertical ? s : s * ws.list.length) : 0
        implicitHeight: visible ? (root.vertical ? s * ws.list.length : s) : 0
        Repeater {
          model: ws.kind === "icons" ? ws.list.length : 0
          Rectangle {
            required property int index
            readonly property bool on: slots.used[index] ?? false
            readonly property real a: on && !(slots.used[index - 1] ?? false) ? slots.s / 2 : 0
            readonly property real b: on && !(slots.used[index + 1] ?? false) ? slots.s / 2 : 0
            x: root.vertical ? 0 : index * slots.s; y: root.vertical ? index * slots.s : 0
            width: slots.s; height: slots.s; color: Theme.secondC; opacity: on ? 1 : 0
            topLeftRadius: a; topRightRadius: root.vertical ? a : b; bottomLeftRadius: root.vertical ? b : a; bottomRightRadius: b
            Behavior on opacity { NumberAnimation { duration: Theme.ms(200) } }
          }
        }
        Rectangle {
          property real lead: slots.now
          property real trail: slots.now
          Behavior on lead { NumberAnimation { duration: Theme.ms(140); easing.type: Easing.OutCubic } }
          Behavior on trail { NumberAnimation { duration: Theme.ms(380); easing.type: Easing.OutCubic } }
          readonly property real a: Math.min(lead, trail) * slots.s + 2
          readonly property real l: (Math.abs(lead - trail) + 1) * slots.s - 4
          x: root.vertical ? 2 : a; y: root.vertical ? a : 2
          width: root.vertical ? slots.s - 4 : l; height: root.vertical ? l : slots.s - 4; radius: (slots.s - 4) / 2; color: Theme.accent
        }
        Repeater {
          model: slots.visible ? ws.list : []
          Item {
            id: slot
            required property int modelData
            required property int index
            readonly property var real: Hyprland.workspaces.values.find((w) => w.id === modelData)
            readonly property bool here: index === slots.now
            // The biggest window stands for the workspace.
            readonly property string app: { let top = 0, name = ""; for (const w of real?.toplevels.values ?? []) { const z = w.lastIpcObject?.size, a = z ? z[0] * z[1] : 1; if (a >= top) { top = a; name = w.lastIpcObject?.class ?? "" } } return name }
            x: root.vertical ? 0 : index * slots.s; y: root.vertical ? index * slots.s : 0
            width: slots.s; height: slots.s
            Icon { visible: !!slot.app && ws.kind === "symbols"; anchors.centerIn: parent; size: Math.round(slots.s * 0.58); name: Sys.symbolFor(slot.app); on: slot.here; color: slot.here ? Theme.ink : Theme.fg }
            AppIcon { visible: !!slot.app && ws.kind === "icons"; anchors.centerIn: parent; size: Math.round(slots.s * 0.66); icon: Sys.iconFor(slot.app) }
            Rectangle { visible: !slot.app; anchors.centerIn: parent; width: 5; height: 5; radius: 3; color: slot.here ? Theme.ink : slots.used[slot.index] ? Theme.secondInk : Theme.line }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ws.go(slot.modelData) }
          }
        }
      }
      Repeater {
        model: ScriptModel { values: ws.slotted || ws.shapes ? [] : ws.list }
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
          color: here ? Theme.accent : map ? Theme.secondC : ws.kind === "dots" ? (used ? Theme.fg : Theme.line) : used ? Theme.secondC : "transparent"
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
      id: tt
      readonly property var win: ToplevelManager.activeToplevel
      // Its length is fixed, or every new title would move the bar.
      readonly property int room: Math.min(Cfg.o.bar.titleMax, root.bar.len * 0.22)
      implicitWidth: root.vertical ? root.cell : room
      implicitHeight: root.vertical ? room : root.cell
      spacing: 8
      // The app's name, then the title without it: many apps repeat it at the end.
      readonly property string app: { const id = win?.appId ?? ""; DesktopEntries.applications.values.length; return !win ? "Desktop" : DesktopEntries.heuristicLookup(id)?.name || id }
      readonly property string what: { const x = win?.title ?? "", at = x.length - app.length; return x === app ? "" : app && at > 0 && x.toLowerCase().endsWith(app.toLowerCase()) ? x.slice(0, at).replace(/\s*[-–—|:·]\s*$/, "") : x }
      readonly property real space: room - root.ic - spacing - pad * 2
      onClicked: (e) => { if (e.button === Qt.MiddleButton) win?.close(); else root.bar.toggle("window", tt) }
      Spot { bar: root.bar; to: "window" }
      Icon { name: tt.win ? Sys.symbolFor(tt.win.appId) : "desktop_windows"; on: true; size: root.ic; color: tt.ink }
      Item {
        implicitWidth: root.vertical ? turned.height : turned.width; implicitHeight: root.vertical ? turned.width : turned.height
        Row {
          id: turned
          anchors.centerIn: parent; rotation: root.vertical ? 90 : 0; spacing: 8
          Txt { id: named; text: tt.app; width: Math.min(implicitWidth, tt.what ? tt.space * 0.5 : tt.space); step: -1; weight: Font.DemiBold; color: tt.ink }
          Txt { visible: tt.what; text: tt.what; width: Math.max(0, Math.min(implicitWidth, tt.space - named.width - 8)); step: -1; color: tt.active ? tt.ink : Theme.dim }
        }
      }
    }
  }

  Component {
    id: clock
    Pill {
      id: ck
      panel: "dashboard"; rest: Cfg.o.bar.clockRecolour ? Theme.accent : Theme.fg; spacing: root.vertical ? 0 : 8
      SystemClock { id: time; precision: Cfg.o.bar.clock.includes("ss") ? SystemClock.Seconds : SystemClock.Minutes }
      Txt { visible: !root.vertical; text: Qt.formatDateTime(time.date, Cfg.o.bar.clock); step: 3; color: ck.ink; weight: Font.Bold; font.features: ({ tnum: 1 }) }
      Txt { visible: !root.vertical && text; text: Cfg.o.bar.date ? Qt.formatDateTime(time.date, Cfg.o.bar.date) : ""; step: -1; color: ck.active ? ck.ink : Theme.dim }
      Repeater {
        model: root.vertical ? Qt.formatDateTime(time.date, Cfg.o.bar.clock).split(/[: ]/) : []
        Txt { required property string modelData; text: modelData; font.pixelSize: Theme.size + 2; font.features: ({ tnum: 1 }); lineHeight: 0.9; height: implicitHeight - 6; verticalAlignment: Text.AlignVCenter; weight: Font.Bold; color: ck.ink }
      }
    }
  }

  Component {
    id: media
    Pill {
      id: md
      readonly property var p: Media.player
      panel: "media"; scrolls: true; shown: !!p; pad: 4; spacing: 8
      onClicked: (e) => { if (e.button === Qt.MiddleButton) p?.togglePlaying() }
      onWheel: (d) => d > 0 ? p?.next() : p?.previous()
      Tune { cell: root.cell }
      Txt { visible: !root.vertical; text: !md.p ? "No media" : md.p.trackTitle; width: Math.min(implicitWidth, 180); step: -1; weight: Font.DemiBold; color: md.ink }
      Txt { visible: !root.vertical && text; text: md.p?.trackArtist ?? ""; width: Math.min(implicitWidth, 120); step: -1; color: md.active ? md.ink : Theme.dim }
      Item { visible: !root.vertical; implicitWidth: 2; implicitHeight: 1 }      // the round cover needs less room at its end than text
    }
  }

  Component {
    id: stats
    Pill {
      id: sp
      spacing: root.vertical ? 8 : 12
      onClicked: (e) => { if (e.button === Qt.LeftButton) root.bar.dash("perf", sp); else Sys.sh(Cfg.o.apps.terminal + " btop") }
      TextMetrics { id: wide; font.family: Theme.font; font.pixelSize: Theme.size - 1; font.bold: true; text: "88%" }
      Repeater {
        model: ["CPU", "RAM"]
        Grid {
          id: gauge
          required property string modelData
          readonly property real v: modelData === "CPU" ? Sys.cpu : Sys.mem
          readonly property int n: Math.round(v * 100)
          columns: root.vertical ? 1 : 3; spacing: root.vertical ? 1 : 6; horizontalItemAlignment: Grid.AlignHCenter; verticalItemAlignment: Grid.AlignVCenter
          Ring { eased: false; size: Math.round(root.ic * 0.9); line: 3; value: Math.round(gauge.v * 50) / 50; color: sp.active ? sp.ink : gauge.v > 0.9 ? Theme.bad : gauge.v > 0.75 ? Theme.warn : Theme.accent; track: Theme.faint }
          Txt { text: gauge.modelData; step: root.vertical ? -4 : -2; color: Theme.dim }
          // Fixed width, or the bar re-centres on every change. Only a full 100 goes without its sign.
          Txt { text: root.vertical || gauge.n > 99 ? gauge.n : gauge.n + "%"; width: root.vertical ? implicitWidth : Math.ceil(wide.advanceWidth) + 1; step: root.vertical ? -2 : -1; weight: Font.DemiBold; font.features: ({ tnum: 1 }) }
        }
      }
    }
  }

  Component {
    id: weather
    Pill {
      id: wp
      shown: Weather.ok; spacing: root.vertical ? 0 : 8
      onClicked: (e) => { if (e.button === Qt.LeftButton) root.bar.dash("today", wp); else Weather.refresh() }
      Icon { name: Weather.icon; on: true; size: root.ic; color: Theme.accent }
      Txt { text: Weather.ok ? Weather.now.t + "°" : ""; step: -1; weight: Font.DemiBold; color: wp.ink }
    }
  }
  Component {
    id: updates
    Pill {
      id: up
      readonly property bool some: Updates.count > 0
      shown: some || Cfg.o.updates.on && Cfg.o.updates.always; spacing: root.vertical ? 2 : 8; pad: some ? Math.round(root.pd * 0.8) : 0; rest: Theme[Cfg.o.bar.updatesColor] ?? Theme.fg
      // Left installs, or opens the menu when nothing waits. Right opens the menu and the middle button looks again. `panel` would give the left button to the menu.
      active: root.bar.panel === "updates"
      Component.onCompleted: root.bar.homes.updates = up
      Component.onDestruction: if (root.bar.homes.updates === up) delete root.bar.homes.updates
      Spot { bar: root.bar; to: "updates"; active: Cfg.o.drawers.updatesHover }
      onClicked: (e) => { if (e.button === Qt.LeftButton && up.some) Updates.install(); else if (e.button !== Qt.MiddleButton) root.bar.toggle("updates", up); else Updates.check() }
      Icon { name: "deployed_code_update"; size: root.ic; color: up.ink }
      Count { visible: up.some; n: Updates.count; cell: root.cell; on: up.active; vivid: root.vivid }
    }
  }
  // The first line a command of yours prints.
  Component {
    id: command
    Pill {
      id: cp
      property string out: ""
      shown: Cfg.o.bar.cmd !== ""; spacing: 8
      onClicked: { if (Cfg.o.bar.cmdClick) Sys.sh(Cfg.o.bar.cmdClick); again.restart() }
      Timer { id: again; interval: 400; onTriggered: cmdP.running = true }
      Timer { interval: Cfg.o.bar.cmdEvery * 1000; repeat: true; triggeredOnStart: true; running: cp.shown; onTriggered: cmdP.running = true }
      Process { id: cmdP; command: ["sh", "-c", Cfg.o.bar.cmd]; stdout: StdioCollector { onStreamFinished: cp.out = text.split("\n")[0].trim() } }
      Icon { visible: name; name: Cfg.o.bar.cmdIcon; size: root.ic; color: cp.ink }
      Txt { visible: !root.vertical && text; text: cp.out; width: Math.min(implicitWidth, 240); step: -1; weight: Font.Medium; color: cp.ink }
    }
  }

  // The live island. It belongs in the middle of the bar. Where the bar is no more than a bulge around it, that is its surface already.
  Component {
    id: island
    Item {
      implicitWidth: isle.implicitWidth; implicitHeight: isle.implicitHeight
      Rectangle { visible: root.plate && !root.bar.cut && !root.bar.form && !root.bar.afloat; anchors.fill: parent; radius: root.cell / 2; color: Theme.ctl }
      Island { id: isle; bar: root.bar; cell: root.cell }
    }
  }
  Component {
    id: shelf
    Pill {
      id: sf
      panel: "shelf"; shown: Shelf.count > 0 || root.bar.panel === "shelf"; spacing: root.vertical ? 2 : 8; pad: Math.round(root.pd * 0.8)
      Icon { name: "inventory_2"; on: Shelf.count > 0; size: root.ic; color: sf.ink }
      Count { n: Shelf.count; cell: root.cell; on: sf.active; vivid: root.vivid }
    }
  }
  Component { id: mirror; Pill { id: mp; panel: "mirror"; pad: 0; Icon { name: "photo_camera_front"; size: root.ic; color: mp.ink } } }
  Component {
    id: usage
    Pill {
      id: us
      panel: "usage"; shown: AiUsage.list.length > 0; spacing: root.vertical ? 8 : 14
      Component.onCompleted: AiUsage.users++
      Component.onDestruction: AiUsage.users--
      Spot { bar: root.bar; to: "usage"; active: Cfg.o.drawers.aiHover }
      Repeater {
        model: AiUsage.list
        Grid {
          required property var modelData
          readonly property int used: Math.round(modelData.top.used)
          columns: root.vertical ? 1 : 2; spacing: root.vertical ? 2 : 8; horizontalItemAlignment: Grid.AlignHCenter; verticalItemAlignment: Grid.AlignVCenter
          Ring { eased: false; size: Math.max(18, root.cell - 12); icon: modelData.icon; value: modelData.top.used / 100; color: us.active ? us.ink : AiUsage.ink(modelData.top.used); track: us.active ? Theme.tint(us.ink, 0.2) : Theme.faint }
          Txt { text: parent.used + "%"; color: us.active ? us.ink : parent.used >= 75 ? AiUsage.ink(parent.used) : Theme.fg; step: root.vertical ? -3 : -1; weight: Font.DemiBold }
        }
      }
    }
  }
  Component { id: ai; Pill { id: aip; panel: "ai"; active: root.bar.panel === "ai" || root.bar.panel === "dashboard" && Cfg.o.dash === "ai"; pad: 0; Icon { name: "auto_awesome"; size: root.ic; color: aip.ink } } }

  // Small tools. Add your own: [icon, what it does].
  Component {
    id: utils
    Pill {
      pad: 4; spacing: 0
      Repeater {
        model: [["screenshot_region", () => Shots.take("area")], ["colorize", () => Sys.sh("hyprpicker -a")], [Theme.wantsDark ? "light_mode" : "dark_mode", () => Cfg.set("theme.mode", Theme.wantsDark ? "light" : "dark")]]
        Btn { required property var modelData; h: root.cell - 8; flat: true; iconSize: root.ic; ink: Theme.fg; icon: modelData[0]; onClicked: modelData[1]() }
      }
    }
  }

  Component {
    id: tray
    Pill {
      id: tr
      readonly property bool compact: Cfg.o.tray.compact
      property bool expanded: false
      readonly property bool open: !compact || expanded
      // Passive icons show too: Spotify calls itself passive while it is running. The list can name icons to leave out.
      readonly property var list: SystemTray.items.values.filter((i) => !(Cfg.o.tray.hiddenIcons ?? []).includes(i.id))
      shown: list.length > 0
      clip: true
      spacing: compact && !expanded ? 2 : 10
      Behavior on implicitWidth { enabled: tr.compact; Move { base: 320 } }
      Behavior on implicitHeight { enabled: tr.compact; Move { base: 320 } }
      onCompactChanged: if (tr.compact) tr.expanded = false
      function url(p) { const s = String(p); if (s.startsWith("~")) return "file://" + Cfg.path(s); return s.includes("://") || s.startsWith("/") ? Qt.resolvedUrl(s) : s }
      // A per-app override, then the icon as the app gave it (AppIcon resolves ?path= too).
      function iconFor(i) {
        for (const s of Cfg.o.tray.iconSubs ?? []) if (s.id === i.id) { if (s.image) return url(s.image); if (s.icon) return Quickshell.iconPath(s.icon, true) }
        return i.icon || ""
      }
      Repeater {
        model: ScriptModel { values: tr.list }
        AppIcon {
          id: it
          required property var modelData
          visible: tr.open
          size: Math.min(24, root.cell - 6); source: tr.iconFor(modelData)
          tint: Cfg.o.tray.recolour ? Theme.second : "transparent"
          QsMenuOpener { menu: it.modelData.menu }     // keeps the menu loaded; some apps take seconds to send it
          HoverHandler { margin: 4; onHoveredChanged: if (!hovered) root.bar.unpoint(); else if (root.bar.trayHover && it.modelData.hasMenu) root.bar.pointTray(it.modelData, it) }
          MouseArea {
            anchors.fill: parent; anchors.margins: -4; acceptedButtons: Qt.LeftButton | Qt.RightButton; cursorShape: Qt.PointingHandCursor
            onClicked: (e) => {
              const i = it.modelData
              // Left activates and right asks for the secondary action, like Caelestia. Menu-only apps and
              // bars with hover menus off still open the menu on a left click.
              if (e.button === Qt.RightButton) i.secondaryActivate()
              else if (i.hasMenu && (i.onlyMenu || !root.bar.trayHover)) root.bar.trayMenu(i, it)
              else i.activate()
            }
          }
        }
      }
      Item {
        id: unfold
        visible: tr.compact && tr.list.length > 0
        implicitWidth: root.ic; implicitHeight: root.ic
        Icon {
          anchors.centerIn: parent
          name: "expand_more"; size: root.ic; color: Theme.dim
          rotation: root.vertical ? (tr.expanded ? 0 : 180) : (tr.expanded ? -90 : 90)
          Behavior on rotation { Move { base: 260 } }
        }
        MouseArea {
          anchors.fill: parent; anchors.margins: -root.pd; cursorShape: Qt.PointingHandCursor
          Accessible.role: Accessible.Button; Accessible.name: tr.expanded ? "Collapse tray" : "Expand tray"
          onClicked: tr.expanded = !tr.expanded
        }
      }
      // How many icons the arrow hides.
      Txt { visible: tr.compact && !tr.expanded; text: tr.list.length; step: -1; weight: Font.DemiBold }
    }
  }

  Component {
    id: status
    Pill {
      id: st
      panel: "controls"; rest: Theme.fg
      onClicked: (e) => { if (e.button === Qt.RightButton) root.bar.toggle("controls", st) }      // on an icon, left opens its own panel
      onWheel: (d) => Sys.setVolume(Sys.volume + d * Cfg.o.sound.step / 100)
      readonly property var bat: UPower.displayDevice
      Rectangle {
        visible: Recorder.on; width: root.vertical ? root.cell - 8 : 74; height: root.cell - 10; radius: height / 2; color: Theme.bad
        Row {
          anchors.centerIn: parent; spacing: 4
          Icon { name: "stop"; on: true; size: 18; color: Theme.badC }
          Txt { visible: !root.vertical; text: Recorder.time; step: -2; weight: Font.Bold; color: Theme.badC; font.features: ({ tnum: 1 }); anchors.verticalCenter: parent.verticalCenter }
        }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Recorder.stop() }
      }
      FrameStatus { bar: root.bar; size: root.ic; cell: root.cell; ink: st.ink; plain: st.active }
    }
  }
}
