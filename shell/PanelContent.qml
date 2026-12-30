import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Mpris
import Quickshell.Hyprland
import "Schema.js" as Schema

// What the bar can open. Add a panel: write a component, name it in `parts`,
// then open it from a widget (panel: "name") or a shortcut (ipc: "panel name").
Item {
  id: root
  required property var bar
  property string name
  property real rise: 0
  readonly property var parts: ({ launcher, controls, calendar, media, session, overview, capture })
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
        RowLayout {
          Txt { text: Qt.formatDateTime(now.date, Cfg.o.bar.clock.replace(":ss", "")); font.pixelSize: Theme.size * 3; font.weight: Font.Bold; Layout.fillWidth: true }
          Txt { text: Qt.formatDate(now.date, "dddd d MMMM"); color: Theme.dim }
        }
        RowLayout {
          Txt { text: Qt.formatDate(cal.month, "MMMM yyyy"); font.weight: Font.Bold; Layout.fillWidth: true }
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
              width: Math.floor((cal.width - 48) / 7); height: head ? 28 : 38; radius: height / 2
              color: today ? Theme.accent : "transparent"
              Txt {
                anchors.centerIn: parent; step: -1
                text: head ? Qt.formatDate(new Date(2023, 0, 1 + cal.first + index), "ddd").slice(0, 2) : d.getDate()
                color: today ? Theme.ink : head || d.getMonth() !== cal.month.getMonth() ? Theme.dim : Theme.fg
                opacity: !head && d.getMonth() !== cal.month.getMonth() ? 0.55 : 1
                font.weight: today || head ? Font.Bold : Font.Normal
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
      implicitWidth: 460; implicitHeight: 196
      Timer { running: md.p?.isPlaying ?? false; interval: 1000; repeat: true; onTriggered: md.p.positionChanged() }
      RowLayout {
        anchors { fill: parent; margins: 24 }
        spacing: 20
        ClippingRectangle {
          implicitWidth: 148; implicitHeight: 148; radius: Theme.inner; color: Theme.card
          Image { anchors.fill: parent; source: md.p?.trackArtUrl ?? ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(296, 296) }
          Icon { anchors.centerIn: parent; visible: !md.p?.trackArtUrl; name: "music_note"; size: 48; color: Theme.dim }
        }
        ColumnLayout {
          Layout.fillWidth: true
          spacing: 4
          Txt { Layout.fillWidth: true; text: md.p?.trackTitle || "Nothing playing"; step: 3; font.weight: Font.Bold }
          Txt { Layout.fillWidth: true; text: md.p?.trackArtist || "Start something in any player"; color: Theme.dim }
          Item { Layout.fillHeight: true }
          Slide { Layout.fillWidth: true; h: 16; visible: md.p?.lengthSupported ?? false; enabled: md.p?.canSeek ?? false; to: Math.max(1, md.p?.length ?? 1); value: md.p?.position ?? 0; onMoved: (v) => md.p.position = v }
          RowLayout {
            Layout.topMargin: 6; spacing: 8
            Btn { h: 44; icon: "skip_previous"; enabled: md.p?.canGoPrevious ?? false; onClicked: md.p.previous() }
            Btn { h: 44; implicitWidth: 72; on: true; icon: md.p?.isPlaying ? "pause" : "play_arrow"; enabled: md.p?.canTogglePlaying ?? false; onClicked: md.p.togglePlaying() }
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
          width: 78; height: 100; radius: sel ? 39 : Theme.inner
          color: sel ? Theme.accent : Theme.card
          Behavior on radius { NumberAnimation { duration: Theme.ms(240) } }
          Behavior on color { ColorAnimation { duration: Theme.ms(180) } }
          Column {
            anchors.centerIn: parent; spacing: 8
            Icon { anchors.horizontalCenter: parent.horizontalCenter; name: modelData[0]; size: 28; on: sel; color: sel ? Theme.ink : Theme.fg }
            Txt { anchors.horizontalCenter: parent.horizontalCenter; text: modelData[1]; step: -3; font.weight: Font.Medium; color: sel ? Theme.ink : Theme.fg }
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
      ["restart_alt", "Restart", () => Sys.sh("systemctl reboot")], ["power_settings_new", "Shut down", () => Sys.sh("systemctl poweroff")] ] }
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
            color: sm.containsMouse ? Theme.ctl : Theme.card
            border.width: here ? 2 : 0; border.color: Theme.accent
            Txt { anchors.centerIn: parent; text: sp.modelData; font.pixelSize: 40; font.weight: Font.Bold; color: Theme.dim; opacity: 0.35 }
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
                radius: 10; color: wm.containsMouse ? Theme.accent : Theme.ctl; border.width: 1; border.color: Theme.bg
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
