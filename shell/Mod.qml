import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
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
  readonly property bool framed: Cfg.o.bar.style === "frame"      // a quiet rail: plain glyphs, few pills
  readonly property int cell: framed ? Math.max(26, Math.min(t - 20, 44)) : Math.min(t - 10, 44)   // height of a widget inside the bar
  readonly property int ic: Math.round(cell * 0.55)
  readonly property var parts: ({ launcher, workspaces, apps, title, clock, media, stats, tray, status, settings, session, utils, weather, updates, command, island, shelf, mirror, ai })
  readonly property bool flat: Cfg.o.bar.style === "full" || Cfg.o.bar.style === "hug"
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
    property bool scrolls: false               // does something of its own when scrolled on the frame bar
    Component.onCompleted: if (panel) root.bar.homes[panel] = pill
    Component.onDestruction: if (panel && root.bar.homes[panel] === pill) delete root.bar.homes[panel]
    implicitWidth: root.vertical ? root.cell : Math.max(root.cell, grid.implicitWidth + pad * 2)
    implicitHeight: root.vertical ? Math.max(root.cell, grid.implicitHeight + pad * 2) : root.cell
    radius: Math.min(root.cell / 2, root.flat ? Math.max(8, Theme.radius * 0.5) : root.cell / 2)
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
      onWheel: (e) => { const d = e.angleDelta.y > 0 ? 1 : -1; if (root.framed && !pill.scrolls) { const p = mapToItem(null, e.x, e.y); root.bar.scroll(root.vertical ? p.y : p.x, d) } else pill.wheel(d) }
    }
    Along {
      id: grid
      anchors.centerIn: parent
      vertical: root.vertical
      spacing: 10
      horizontalItemAlignment: Grid.AlignHCenter; verticalItemAlignment: Grid.AlignVCenter
    }
  }

  Component { id: launcher; Pill { id: lp; panel: "launcher"; pad: 0; shaped: !root.framed; fill: root.framed ? "transparent" : root.vivid ? Theme.primaryC : Theme.secondC; rest: root.framed ? Theme.third : root.vivid ? Theme.primaryInk : Theme.secondInk; ArchLogo { visible: root.framed; size: root.ic - 2; color: lp.ink } Icon { visible: !root.framed; name: "grid_view"; size: root.ic; color: lp.ink; on: lp.active || lp.hovered } } }
  Component { id: settings; Pill { pad: 0; onClicked: root.bar.settings(); Icon { name: "settings"; size: root.ic } } }
  Component { id: session; Pill { panel: "session"; pad: 0; rest: root.framed ? Theme.bad : Theme.fg; Icon { name: "power_settings_new"; size: root.ic; color: parent.parent.ink } } }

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
      scrolls: true; fill: Theme.card; pad: kind === "dots" ? 13 : slotted || shapes ? 4 : 6
      function go(id) { root.bar.dispatch("hl.dsp.focus({ workspace = " + JSON.stringify(String(id)) + " })", "workspace " + id) }
      onWheel: (d) => go(d > 0 ? "m-1" : "m+1")
      Loader { active: ws.shapes; visible: active; sourceComponent: SpaceShapes { list: ws.list; current: ws.current; vertical: root.vertical; cell: root.cell - 8; onPicked: (id) => ws.go(id) } }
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
      id: tt
      readonly property var win: ToplevelManager.activeToplevel
      shown: root.framed || (!root.vertical && (root.flat || !!win?.title))
      // In the frame its length is fixed, or every new title would move the bar.
      readonly property int room: Math.min(Cfg.o.bar.titleMax, root.bar.len * 0.22)
      implicitWidth: root.vertical ? root.cell : root.framed ? room : Math.max(root.cell, inline.implicitWidth + pad * 2)
      implicitHeight: root.vertical ? room : root.cell
      spacing: 8
      onClicked: (e) => { if (e.button === Qt.MiddleButton) win?.close(); else if (root.framed) root.bar.toggle("window", tt) }
      Spot { bar: root.bar; to: "window" }
      Icon { visible: root.framed; name: tt.win ? Sys.symbolFor(tt.win.appId) : "desktop_windows"; size: root.ic - 2; color: Theme.accent }
      Item {
        visible: root.framed
        implicitWidth: root.vertical ? turned.height : turned.width; implicitHeight: root.vertical ? turned.width : turned.height
        Txt { id: turned; anchors.centerIn: parent; rotation: root.vertical ? 90 : 0; text: tt.win?.title || "Desktop"; width: Math.min(implicitWidth, tt.room - root.ic - 28); color: Theme.accent; font.letterSpacing: 1.4; font.pixelSize: Theme.size + 1 }
      }
      Column {
        id: inline
        visible: !root.framed
        Txt { visible: root.t >= 40; text: tt.win?.appId || "Desktop"; width: Math.min(implicitWidth, Cfg.o.bar.titleMax); step: -4; color: Theme.dim; height: Math.round(root.cell * 0.44) }
        Txt { text: tt.win?.title || "Workspace " + (root.bar.hyprMonitor?.activeWorkspace?.id ?? 1); width: Math.min(implicitWidth, Cfg.o.bar.titleMax); step: -1; weight: Font.Medium; height: Math.round(root.cell * (root.t >= 40 ? 0.52 : 1)) }
      }
    }
  }

  Component {
    id: clock
    Pill {
      id: ck
      readonly property bool bg: root.flat || Cfg.o.bar.clockBg
      panel: "calendar"; pad: root.framed ? (bg ? 12 : 8) : 14; fill: bg ? Theme.card : "transparent"; rest: root.framed ? Theme.third : Theme.fg; spacing: root.framed ? 4 : root.vertical ? 0 : 10
      SystemClock { id: time; precision: Cfg.o.bar.clock.includes("ss") ? SystemClock.Seconds : SystemClock.Minutes }
      Icon { visible: root.framed; name: "calendar_month"; size: root.ic - 2; color: ck.ink }
      Txt { visible: !root.vertical; text: Qt.formatDateTime(time.date, Cfg.o.bar.clock); color: ck.ink; weight: Font.Bold; font.features: ({ tnum: 1 }) }
      Txt { visible: !root.vertical && text; text: Cfg.o.bar.date ? Qt.formatDateTime(time.date, Cfg.o.bar.date) : ""; color: ck.active ? ck.ink : Theme.dim }
      Repeater {
        model: root.vertical ? Qt.formatDateTime(time.date, Cfg.o.bar.clock).split(/[: ]/) : []
        Txt { required property string modelData; required property int index; text: modelData; font.pixelSize: root.framed ? Theme.size + 2 : Math.round(root.cell * 0.56); font.features: ({ tnum: 1 }); lineHeight: 0.9; height: implicitHeight - (root.framed ? 6 : 0); verticalAlignment: Text.AlignVCenter; weight: root.framed ? Font.Medium : Font.Bold; color: ck.active || root.framed ? ck.ink : index === 1 ? Theme.accent : Theme.fg }
      }
    }
  }

  Component {
    id: media
    Pill {
      id: md
      readonly property var p: Media.player
      panel: "media"; scrolls: true; shown: !!p || (root.flat && !root.vertical); pad: root.flat ? 8 : 6; spacing: 8
      fill: root.vivid && !root.flat ? Theme.thirdC : Theme.card; rest: root.vivid && !root.flat ? Theme.thirdInk : Theme.fg
      onClicked: (e) => { if (e.button === Qt.MiddleButton) p?.togglePlaying() }
      onWheel: (d) => d > 0 ? p?.next() : p?.previous()
      Timer { running: root.flat && (md.p?.isPlaying ?? false); interval: 5000; repeat: true; onTriggered: md.p.positionChanged() }
      Ring { eased: false; visible: root.flat; size: root.cell - 8; icon: md.p?.isPlaying ? "pause" : md.p ? "play_arrow" : "music_note"; value: md.p?.lengthSupported ? md.p.position / Math.max(1, md.p.length) : 0; color: md.active ? md.ink : Theme.secondInk }
      ClippingRectangle {
        visible: !root.flat
        implicitWidth: root.cell - 12; implicitHeight: root.cell - 12; radius: width / 2; color: Theme.ctl
        Image { anchors.fill: parent; source: md.p?.trackArtUrl ?? ""; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(64, 64); asynchronous: true }
        Icon { anchors.centerIn: parent; visible: !md.p?.trackArtUrl; name: "music_note"; size: 18 }
      }
      Txt { visible: !root.vertical; text: !md.p ? "No media" : md.p.trackTitle + (root.flat && md.p.trackArtist ? " • " + md.p.trackArtist : ""); width: Math.min(implicitWidth, root.flat ? 220 : 180); step: -1; weight: Font.Medium; color: md.ink }
    }
  }

  Component {
    id: stats
    Pill {
      fill: Theme.card; pad: 12
      id: sp
      onClicked: (e) => { if (e.button === Qt.LeftButton) root.bar.dash("perf", sp); else Sys.sh(Cfg.o.apps.terminal + " btop") }
      Repeater {
        model: [["memory_alt", 0], ["memory", 1]]
        Grid {
          required property var modelData
          readonly property real v: modelData[1] ? Sys.cpu : Sys.mem
          columns: root.vertical ? 1 : 2; spacing: 5; horizontalItemAlignment: Grid.AlignHCenter; verticalItemAlignment: Grid.AlignVCenter
          Ring { eased: false; size: root.cell - 8; icon: modelData[0]; value: Math.round(v * 50) / 50; color: v > 0.9 ? Theme.bad : v > 0.75 ? Theme.warn : Theme.secondInk }
          Txt { text: Math.min(99, Math.round(v * 100)); width: Math.ceil(font.pixelSize * 1.25); horizontalAlignment: Text.AlignHCenter; step: -1; weight: Font.Medium }      // fixed width, or the bar re-centres on every change
        }
      }
    }
  }

  Component {
    id: weather
    Pill {
      id: wp
      shown: Weather.ok; spacing: root.vertical ? 0 : 6; fill: root.flat ? Theme.card : "transparent"; pad: 10
      onClicked: (e) => { if (e.button === Qt.LeftButton) root.bar.dash("today", wp); else Weather.refresh() }
      Icon { name: Weather.icon; on: true; size: root.ic - 2; color: Theme.accent }
      Txt { text: Weather.ok ? Weather.now.t + "°" : ""; step: -1; weight: Font.Medium; color: wp.ink }
    }
  }
  Component {
    id: updates
    Pill {
      id: up
      shown: Updates.count > 0; spacing: root.vertical ? 0 : 6; pad: 10; fill: root.vivid ? Theme.thirdC : Theme.card; rest: root.vivid ? Theme.thirdInk : Theme.fg
      onClicked: (e) => { if (e.button === Qt.LeftButton) Updates.install(); else Updates.check() }
      Icon { name: "deployed_code_update"; size: root.ic - 2; color: up.ink }
      Txt { text: Updates.count; step: -1; weight: Font.Bold; color: up.ink }
    }
  }
  // The first line a command of yours prints.
  Component {
    id: command
    Pill {
      id: cp
      property string out: ""
      shown: Cfg.o.bar.cmd !== ""; spacing: 6; fill: root.flat ? Theme.card : "transparent"
      onClicked: { if (Cfg.o.bar.cmdClick) Sys.sh(Cfg.o.bar.cmdClick); again.restart() }
      Timer { id: again; interval: 400; onTriggered: cmdP.running = true }
      Timer { interval: Cfg.o.bar.cmdEvery * 1000; repeat: true; triggeredOnStart: true; running: cp.shown; onTriggered: cmdP.running = true }
      Process { id: cmdP; command: ["sh", "-c", Cfg.o.bar.cmd]; stdout: StdioCollector { onStreamFinished: cp.out = text.split("\n")[0].trim() } }
      Icon { visible: name; name: Cfg.o.bar.cmdIcon; size: root.ic - 2; color: cp.ink }
      Txt { visible: !root.vertical && text; text: cp.out; width: Math.min(implicitWidth, 240); step: -1; weight: Font.Medium; color: cp.ink }
    }
  }

  // The live island. It belongs in the middle of the "Live" bar, but works in any.
  Component { id: island; Island { bar: root.bar; cell: root.cell } }
  Component {
    id: shelf
    Pill {
      id: sf
      panel: "shelf"; shown: Shelf.count > 0 || root.bar.panel === "shelf"; spacing: root.vertical ? 0 : 6; fill: root.vivid ? Theme.primaryC : Theme.card; rest: root.vivid ? Theme.primaryInk : Theme.fg
      Icon { name: "inventory_2"; on: Shelf.count > 0; size: root.ic - 2; color: sf.ink }
      Txt { text: Shelf.count; step: -1; weight: Font.Bold; color: sf.ink }
    }
  }
  Component { id: mirror; Pill { id: mp; panel: "mirror"; pad: 0; Icon { name: "photo_camera_front"; size: root.ic; color: mp.ink } } }
  Component { id: ai; Pill { id: aip; panel: "ai"; pad: 0; Icon { name: "auto_awesome"; size: root.ic; color: aip.ink } } }

  // Small tools. Add your own: [icon, what it does].
  Component {
    id: utils
    Pill {
      fill: Theme.card; pad: 4; spacing: 2
      Repeater {
        model: [["screenshot_region", () => Sys.sh("hyprshot -m region --output-folder ~/Pictures/Screenshots")], ["colorize", () => Sys.sh("hyprpicker -a")], [Cfg.o.theme.mode === "light" ? "dark_mode" : "light_mode", () => Cfg.set("theme.mode", Cfg.o.theme.mode === "light" ? "dark" : "light")]]
        Btn { required property var modelData; h: root.cell - 8; flat: true; icon: modelData[0]; onClicked: modelData[1]() }
      }
    }
  }

  Component {
    id: tray
    Pill {
      id: tr
      readonly property bool bg: Cfg.o.tray.background
      readonly property bool compact: Cfg.o.tray.compact
      property bool expanded: false
      readonly property bool open: !compact || expanded
      // Passive icons stay hidden, and the list can name icons to leave out.
      readonly property var list: SystemTray.items.values.filter((i) => i.status !== Status.Passive && !(Cfg.o.tray.hiddenIcons ?? []).includes(i.id))
      shown: list.length > 0
      clip: true
      pad: root.framed ? (bg ? 10 : 4) : (bg ? 14 : 10)
      spacing: root.framed ? (bg ? 10 : 8) : (bg ? 12 : 10)
      fill: bg ? Theme.card : "transparent"
      Behavior on implicitWidth { enabled: tr.compact; Move { base: 320 } }
      Behavior on implicitHeight { enabled: tr.compact; Move { base: 320 } }
      HoverHandler { id: compactHover; margin: tr.pad; onHoveredChanged: if (tr.compact) tr.expanded = hovered }
      onCompactChanged: if (tr.compact) tr.expanded = compactHover.hovered
      function url(p) { const s = String(p); if (s.startsWith("~")) return "file://" + Cfg.path(s); return s.includes("://") || s.startsWith("/") ? Qt.resolvedUrl(s) : s }
      // A per-app override, then icons that point at a file next to a theme icon.
      function iconFor(i) {
        for (const s of Cfg.o.tray.iconSubs ?? []) if (s.id === i.id) { if (s.image) return url(s.image); if (s.icon) return Quickshell.iconPath(s.icon, true) }
        let src = i.icon || ""
        const at = src.indexOf("?path=")
        if (at >= 0) {
          const name = src.slice(0, at), path = src.slice(at + 6), file = name.slice(name.lastIndexOf("/") + 1)
          src = Quickshell.iconPath(file, true) || url(path + "/" + file)
        }
        return src
      }
      Repeater {
        model: ScriptModel { values: tr.list }
        AppIcon {
          id: it
          required property var modelData
          visible: tr.open
          size: root.framed ? 24 : root.ic; source: tr.iconFor(modelData)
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
        implicitWidth: root.cell - 8; implicitHeight: root.cell - 8
        Icon {
          anchors.centerIn: parent
          name: "expand_more"; size: root.ic; color: Theme.dim
          rotation: root.vertical ? (tr.expanded ? 0 : 180) : (tr.expanded ? -90 : 90)
          Behavior on rotation { Move { base: 260 } }
        }
        MouseArea {
          anchors.fill: parent; cursorShape: Qt.PointingHandCursor
          Accessible.role: Accessible.Button; Accessible.name: tr.expanded ? "Collapse tray" : "Expand tray"
          onClicked: tr.expanded = !tr.expanded
        }
      }
    }
  }

  Component {
    id: status
    Pill {
      id: st
      readonly property bool bg: Cfg.o.status.background
      panel: "controls"; pad: bg ? 12 : root.framed ? 4 : 8
      fill: !bg ? "transparent" : root.vivid && !root.framed ? Theme.secondC : Theme.card; rest: root.framed ? Theme.second : root.vivid && bg ? Theme.secondInk : Theme.fg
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
      Loader { active: root.framed; visible: active; sourceComponent: FrameStatus { bar: root.bar; size: root.ic - 2; ink: st.ink } }
      Txt { visible: !root.framed && Sys.layouts.length > 1; text: (Sys.layouts[Sys.layoutNow] ?? "").toUpperCase(); step: -2; weight: Font.Bold; color: st.ink }
      Icon { visible: !root.framed; name: Net.icon; size: root.ic - 2; color: st.ink }
      Icon { visible: !root.framed && (Bluetooth.defaultAdapter?.enabled ?? false); name: Bluetooth.devices.values.some((d) => d.connected) ? "bluetooth_connected" : "bluetooth"; size: root.ic - 2; color: st.ink }
      Icon { visible: !root.framed; name: Sys.volumeIcon; size: root.ic - 2; color: st.ink }
      Txt { visible: !root.framed && (st.bat?.isLaptopBattery ?? false); text: Math.round((st.bat?.percentage ?? 0) * 100) + "%"; step: -2; weight: Font.Bold; color: st.ink }
      Icon {
        visible: !root.framed; name: Cfg.o.notif.dnd ? "notifications_off" : "notifications"; size: root.ic - 2; color: st.ink; on: Notifs.count > 0
        Rectangle { visible: Notifs.count > 0 && !Cfg.o.notif.dnd; width: 7; height: 7; radius: 4; color: st.active ? Theme.ink : Theme.accent; anchors { right: parent.right; top: parent.top } }
      }
    }
  }
}
