import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Mpris
import Quickshell.Services.SystemTray
import Quickshell.Hyprland
import "Schema.js" as Schema

// What the bar can open. Add a panel: write a component, name it in `parts`,
// then open it from a widget (panel: "name") or a shortcut (ipc: "panel name").
Item {
  id: root
  required property var bar
  property string name
  property real rise: 0
  readonly property var parts: ({ launcher, controls, calendar, media, session, overview, capture, tray })
  implicitWidth: ld.item?.implicitWidth ?? 0
  implicitHeight: ld.item?.implicitHeight ?? 0
  Loader {
    id: ld
    width: parent.width; height: parent.height; y: root.rise
    active: root.name !== ""
    sourceComponent: root.parts[root.name] ?? null
    focus: true
  }
  Connections {
    target: root.bar
    // Let the closing animation finish, then free the panel.
    function onPanelChanged() { if (root.bar.panel) drop.stop(); else drop.restart() }
  }
  Timer { id: drop; interval: Theme.ms(500); onTriggered: root.name = "" }

  Component { id: launcher; Launcher { bar: root.bar } }
  Component { id: controls; Controls { bar: root.bar } }

  Component {
    id: tray
    Item {
      id: tm
      readonly property var item: root.bar.trayItem
      readonly property bool alive: SystemTray.items.values.includes(item)
      onAliveChanged: if (!alive) root.bar.close()
      implicitWidth: 320; implicitHeight: body.implicitHeight + 24
      Column {
        id: body
        x: 12; y: 12; width: parent.width - 24
        spacing: 6
        Row {
          x: 14; height: 40; spacing: 12
          AppIcon { size: 24; source: tm.item?.icon ?? ""; anchors.verticalCenter: parent.verticalCenter }
          Txt { width: Math.min(implicitWidth, 230); text: tm.item?.tooltipTitle || tm.item?.title || tm.item?.id || ""; weight: Font.Bold; anchors.verticalCenter: parent.verticalCenter }
        }
        TrayMenu { width: parent.width; menu: tm.alive ? tm.item.menu : null; onDone: root.bar.close() }
      }
    }
  }

  Component {
    id: calendar
    Item {
      id: cal
      implicitWidth: 380; implicitHeight: body.implicitHeight + 48
      property int off: 0
      SystemClock { id: now; precision: SystemClock.Minutes }
      readonly property date month: new Date(now.date.getFullYear(), now.date.getMonth() + off, 1)
      readonly property int first: Cfg.o.date.first
      ColumnLayout {
        id: body
        anchors { left: parent.left; right: parent.right; margins: 24; verticalCenter: parent.verticalCenter }
        spacing: 14
        ClippingRectangle {
          Layout.fillWidth: true; implicitHeight: 104; radius: 24; color: Theme.primaryC
          MShape { size: 150; color: Theme.tint(Theme.primaryInk, 0.08); anchors { right: parent.right; rightMargin: -26; verticalCenter: parent.verticalCenter } NumberAnimation on turn { running: Cfg.o.motion.speed > 0; from: 0; to: 360; duration: 60000; loops: Animation.Infinite } }
          Column {
            x: 20; anchors.verticalCenter: parent.verticalCenter
            Txt { text: Qt.formatDateTime(now.date, Cfg.o.bar.clock.replace(":ss", "")); font.pixelSize: Theme.size * 3; weight: Font.Bold; color: Theme.primaryInk }
            Txt { text: Qt.formatDate(now.date, "dddd d MMMM"); color: Theme.primaryInk }
          }
        }
        RowLayout {
          Txt { text: Qt.formatDate(cal.month, "MMMM yyyy"); weight: Font.Bold; Layout.fillWidth: true }
          Btn { h: 34; flat: true; icon: "today"; visible: cal.off !== 0; onClicked: cal.off = 0 }
          Btn { h: 34; flat: true; icon: "chevron_left"; onClicked: cal.off-- }
          Btn { h: 34; flat: true; icon: "chevron_right"; onClicked: cal.off++ }
        }
        Grid {
          Layout.fillWidth: true
          columns: 7
          Repeater {
            model: 49
            Rectangle {
              required property int index
              readonly property bool head: index < 7
              readonly property date d: new Date(cal.month.getFullYear(), cal.month.getMonth(), 1 - (cal.month.getDay() - cal.first + 7) % 7 + index - 7)
              readonly property bool today: !head && d.toDateString() === now.date.toDateString()
              width: Math.floor((cal.width - 48) / 7); height: head ? 28 : 40; radius: height / 2
              color: "transparent"
              MShape { visible: today; anchors.centerIn: parent; size: 40; color: Theme.accent }
              Txt {
                anchors.centerIn: parent; step: -1
                text: head ? Qt.formatDate(new Date(2023, 0, 1 + cal.first + index), "ddd").slice(0, 2) : d.getDate()
                color: today ? Theme.ink : head || d.getMonth() !== cal.month.getMonth() ? Theme.dim : Theme.fg
                opacity: !head && d.getMonth() !== cal.month.getMonth() ? 0.55 : 1
                weight: today || head ? Font.Bold : Font.Normal
              }
            }
          }
        }
      }
    }
  }

  Component {
    id: media
    Item {
      id: md
      readonly property var p: Media.player
      implicitWidth: 480; implicitHeight: 208
      Timer { running: md.p?.isPlaying ?? false; interval: 1000; repeat: true; onTriggered: md.p.positionChanged() }
      RowLayout {
        anchors { fill: parent; margins: 24 }
        spacing: 20
        Item {
          implicitWidth: 160; implicitHeight: 160
          // The mask has to stay visible or Qt never draws it, so it sits hidden behind the plate.
          Item { id: cut; anchors.fill: parent; layer.enabled: true; layer.smooth: true; MShape { anchors.fill: parent; crisp: false; color: Theme.thirdC; turn: plate.turn } }
          MShape { id: plate; anchors.fill: parent; color: Theme.thirdC; NumberAnimation on turn { running: (md.p?.isPlaying ?? false) && Cfg.o.motion.speed > 0; from: plate.turn; to: plate.turn + 360; duration: 24000; loops: Animation.Infinite } }
          Icon { anchors.centerIn: parent; visible: art.status !== Image.Ready; name: "music_note"; size: 56; on: true; color: Theme.thirdInk }
          // Album art cut to the same turning shape.
          Image { id: art; anchors.fill: parent; visible: false; layer.enabled: true; source: md.p?.trackArtUrl ?? ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(320, 320) }
          MultiEffect { anchors.fill: parent; visible: art.status === Image.Ready; source: art; maskEnabled: true; maskSource: cut; maskThresholdMin: 0.5; maskSpreadAtMin: 0.3 }
        }
        ColumnLayout {
          Layout.fillWidth: true
          spacing: 4
          Txt { Layout.fillWidth: true; text: md.p?.trackTitle || "Nothing playing"; step: 3; weight: Font.Bold }
          Txt { Layout.fillWidth: true; text: md.p?.trackArtist || "Start something in any player"; color: Theme.dim }
          Item { Layout.fillHeight: true }
          Wave { Layout.fillWidth: true; visible: md.p?.lengthSupported ?? false; enabled: md.p?.canSeek ?? false; active: md.p?.isPlaying ?? false; value: (md.p?.position ?? 0) / Math.max(1, md.p?.length ?? 1); onMoved: (v) => md.p.position = v * md.p.length }
          RowLayout {
            Layout.topMargin: 6; spacing: 8
            Btn { h: 44; icon: "skip_previous"; enabled: md.p?.canGoPrevious ?? false; onClicked: md.p.previous() }
            Btn { h: 48; implicitWidth: 84; on: true; square: md.p?.isPlaying ?? false; icon: md.p?.isPlaying ? "pause" : "play_arrow"; enabled: md.p?.canTogglePlaying ?? false; onClicked: md.p.togglePlaying() }
            Btn { h: 44; icon: "skip_next"; enabled: md.p?.canGoNext ?? false; onClicked: md.p.next() }
          }
        }
      }
    }
  }

  // A row of big buttons with arrow keys, used by the power and capture menus.
  component Choices: Item {
    id: ch
    property var items: []        // [icon, label, function]
    implicitWidth: items.length * 88 + 20; implicitHeight: 148
    Row {
      id: row
      anchors.centerIn: parent
      spacing: 10
      focus: true
      property int cur: 0
      Component.onCompleted: forceActiveFocus()
      Keys.onLeftPressed: cur = Math.max(0, cur - 1)
      Keys.onRightPressed: cur = Math.min(ch.items.length - 1, cur + 1)
      Keys.onReturnPressed: go(cur)
      function go(i) { root.bar.close(); ch.items[i][2]() }
      Repeater {
        model: ch.items
        Rectangle {
          required property var modelData
          required property int index
          readonly property bool sel: sm.containsMouse || (row.activeFocus && row.cur === index)
          readonly property bool bad: modelData[3] ?? false
          readonly property color tint: sel ? (bad ? Theme.badC : Theme.ink) : bad ? Theme.badInk : Theme.secondInk
          width: 78; height: 100; radius: sel ? 39 : 22
          color: sel ? (bad ? Theme.bad : Theme.accent) : bad ? Theme.badC : Theme.secondC
          Behavior on radius { Move { base: 300 } }
          Ripple { area: sm; ink: parent.tint; hover: 0 }
          Behavior on color { ColorAnimation { duration: Theme.ms(180) } }
          Column {
            anchors.centerIn: parent; spacing: 8
            Icon { anchors.horizontalCenter: parent.horizontalCenter; name: modelData[0]; size: 28; on: sel; color: tint }
            Txt { anchors.horizontalCenter: parent.horizontalCenter; text: modelData[1]; step: -3; weight: Font.Medium; color: tint }
          }
          MouseArea { id: sm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onEntered: row.cur = index; onClicked: row.go(index) }
        }
      }
    }
  }
  Component {
    id: session
    Choices { items: [
      ["lock", "Lock", () => Sys.lock()], ["bedtime", "Sleep", () => Sys.sh("systemctl suspend")],
      ["logout", "Log out", () => root.bar.dispatch("hl.dsp.exit()", "exit")],     // a clean exit, so SDDM comes back
      ["restart_alt", "Restart", () => Sys.sh("systemctl reboot")], ["power_settings_new", "Shut down", () => Sys.sh("systemctl poweroff"), true] ] }
  }
  Component {
    id: capture
    Choices {
      function run(a) { Sys.sh("sleep 0.6; " + Schema.ACTIONS.find((x) => x.a === a).cmd) }      // after the panel has closed
      items: [["screenshot_region", "Area", () => run("shotArea")], ["select_window", "Window", () => run("shotWindow")],
        ["screenshot_monitor", "Screen", () => run("shotScreen")], ["colorize", "Colour", () => run("colorPick")]]
    }
  }

  // Every workspace with its windows in place. Click a window to go to it, or a workspace to switch.
  Component {
    id: overview
    Item {
      id: ov
      readonly property var mon: root.bar.hyprMonitor
      readonly property var spaces: {
        const real = Hyprland.workspaces.values.filter((w) => w.id > 0), ids = real.map((w) => w.id)
        for (let i = 1; ids.length < 6; i++) if (!ids.includes(i)) ids.push(i)
        return ids.sort((a, b) => a - b).slice(0, 12)
      }
      readonly property int cols: 3
      implicitWidth: cols * 268 + 28; implicitHeight: Math.ceil(spaces.length / cols) * 158 + 28
      Component.onCompleted: Hyprland.refreshToplevels()
      Grid {
        anchors.centerIn: parent
        columns: ov.cols; spacing: 8
        Repeater {
          model: ov.spaces
          Rectangle {
            id: sp
            required property int modelData
            readonly property var ws: Hyprland.workspaces.values.find((w) => w.id === modelData)
            readonly property var m: ws?.monitor ?? ov.mon
            readonly property real mw: (m?.width ?? 1920) / (m?.scale ?? 1)
            readonly property real mh: (m?.height ?? 1080) / (m?.scale ?? 1)
            readonly property bool here: (ov.mon?.activeWorkspace?.id ?? 1) === modelData
            readonly property real k: Math.min((width - 8) / mw, (height - 8) / mh)
            width: 260; height: 150; radius: Theme.inner; clip: true
            color: here ? Theme.primaryC : sm.containsMouse ? Theme.high : Theme.card
            Behavior on color { ColorAnimation { duration: Theme.ms(160) } }
            Txt { anchors.centerIn: parent; text: sp.modelData; font.pixelSize: 40; weight: Font.Bold; color: Theme.dim; opacity: 0.35 }
            MouseArea { id: sm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { root.bar.close(); root.bar.dispatch("hl.dsp.focus({ workspace = \"" + sp.modelData + "\" })", "workspace " + sp.modelData) } }
            Repeater {
              model: sp.ws?.toplevels.values ?? []
              Rectangle {
                id: tw
                required property var modelData
                readonly property var ipc: modelData.lastIpcObject
                visible: ipc?.at !== undefined
                x: visible ? 4 + (ipc.at[0] - (sp.m?.x ?? 0)) * sp.k : 0; y: visible ? 4 + (ipc.at[1] - (sp.m?.y ?? 0)) * sp.k : 0
                width: visible ? Math.max(24, ipc.size[0] * sp.k - 2) : 0; height: visible ? Math.max(24, ipc.size[1] * sp.k - 2) : 0
                radius: 12; color: wm.containsMouse ? Theme.accent : Theme.secondC
                AppIcon { anchors.centerIn: parent; size: Math.min(36, parent.height - 8); icon: DesktopEntries.heuristicLookup(tw.ipc?.class ?? "")?.icon ?? "" }
                MouseArea { id: wm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { root.bar.close(); root.bar.dispatch("hl.dsp.focus({ window = \"address:0x" + tw.modelData.address + "\" })", "focuswindow address:0x" + tw.modelData.address) } }
              }
            }
          }
        }
      }
    }
  }
}
