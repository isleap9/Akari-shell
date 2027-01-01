import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell.Widgets
import Quickshell.Services.SystemTray
import qs.ai
import qs.bar
import qs.core
import qs.launcher
import qs.services
import qs.ui
import qs.wallpaper
import "../core/Schema.js" as Schema

// What the bar can open. Add a panel: write a component, name it in `parts`,
// then open it from a widget (panel: "name") or a shortcut (ipc: "panel name").
Item {
  id: root
  required property var bar
  property string name
  readonly property var parts: ({ launcher, controls, dashboard, media, session, overview, capture, keys, tray, shelf, mirror, ai, net, blue, sound, locks, battery, usage, updates, layout, window, levels, notices, tools, wallpapers, dock, shot, inuse, downloads, talk })
  implicitWidth: ld.item?.implicitWidth ?? 0
  implicitHeight: ld.item?.implicitHeight ?? 0
  Loader {
    id: ld
    width: parent.width; height: parent.height
    active: root.name !== ""
    sourceComponent: root.parts[root.name] ?? null
    focus: true
  }
  Component { id: launcher; Launcher { bar: root.bar } }
  Component { id: controls; Loader { sourceComponent: Cfg.o.bar.controls !== "sidebar" ? panel : side; Component { id: side; FrameSide { bar: root.bar } } Component { id: panel; Controls { bar: root.bar } } } }

  Component {
    id: tray
    Item {
      id: tm
      readonly property var item: root.bar.trayItem
      readonly property bool alive: SystemTray.items.values.includes(item)
      onAliveChanged: if (!alive) root.bar.close()
      implicitWidth: list.implicitWidth + 32
      implicitHeight: list.implicitHeight + 32
      FrameTray { id: list; x: 16; y: 16; menu: tm.alive ? tm.item.menu : null; onDone: root.bar.close(); onPathChanged: if (root.bar.panel === "tray") root.bar.deep = path.length > 0 }
      HoverHandler { onHoveredChanged: root.bar.trayHold(hovered) }
    }
  }

  Component { id: dashboard; FrameDash { bar: root.bar } }
  Component { id: shelf; ShelfPanel { bar: root.bar } }
  Component { id: ai; Chat { bar: root.bar } }
  Component { id: mirror; Item { implicitWidth: 560; implicitHeight: 420; ClippingRectangle { anchors { fill: parent; margins: 14 } radius: 26; color: Theme.card; Loader { anchors.fill: parent; source: "Mirror.qml" } } } }
  Component { id: inuse; Peeks { bar: root.bar; kind: "inuse" } }
  Component { id: talk; Peeks { bar: root.bar; kind: "talk" } }
  Component { id: downloads; Peeks { bar: root.bar; kind: "downloads" } }
  Component { id: net; Peeks { bar: root.bar; kind: "net" } }
  Component { id: blue; Peeks { bar: root.bar; kind: "blue" } }
  Component { id: sound; Peeks { bar: root.bar; kind: "sound" } }
  Component { id: locks; Peeks { bar: root.bar; kind: "locks" } }
  Component { id: battery; Peeks { bar: root.bar; kind: "battery" } }
  Component { id: usage; Peeks { bar: root.bar; kind: "usage" } }
  Component { id: updates; Peeks { bar: root.bar; kind: "updates" } }
  Component { id: layout; Peeks { bar: root.bar; kind: "layout" } }
  Component { id: window; Peeks { bar: root.bar; kind: "window" } }
  Component { id: levels; Peeks { bar: root.bar; kind: "levels" } }
  Component { id: notices; Peeks { bar: root.bar; kind: "notices" } }
  Component { id: tools; Peeks { bar: root.bar; kind: "tools" } }
  Component {
    id: dock
    Item {
      readonly property bool flat: root.bar.dockEdge === "top" || root.bar.dockEdge === "bottom"
      implicitWidth: row.implicitWidth + (flat ? 20 : 12); implicitHeight: row.implicitHeight + (flat ? 12 : 20)
      AppRow { id: row; anchors.centerIn: parent; vertical: !parent.flat; size: Cfg.o.dock.size; running: Cfg.o.dock.running }
    }
  }
  Component { id: shot; FrameShot {} }
  Component { id: keys; Binds { bar: root.bar } }
  Component { id: wallpapers; Wallpapers { bar: root.bar } }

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
          Item { id: cut; anchors.fill: parent; layer.enabled: true; layer.smooth: true; MShape { anchors.fill: parent; crisp: false; color: Cover.thirdC; turn: plate.turn } }
          MShape { id: plate; anchors.fill: parent; color: Cover.thirdC; NumberAnimation on turn { running: (md.p?.isPlaying ?? false) && Cfg.o.motion.speed > 0; from: plate.turn; to: plate.turn + 360; duration: 24000; loops: Animation.Infinite } }
          Icon { anchors.centerIn: parent; visible: art.status !== Image.Ready; name: "music_note"; size: 56; on: true; color: Cover.thirdInk }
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
          Wave { hue: Cover; Layout.fillWidth: true; visible: md.p?.lengthSupported ?? false; enabled: md.p?.canSeek ?? false; active: md.p?.isPlaying ?? false; value: (md.p?.position ?? 0) / Math.max(1, md.p?.length ?? 1); onMoved: (v) => md.p.position = v * md.p.length }
          RowLayout {
            Layout.topMargin: 6; spacing: 8
            Btn { hue: Cover; h: 44; icon: "skip_previous"; enabled: md.p?.canGoPrevious ?? false; onClicked: md.p.previous() }
            Btn { hue: Cover; h: 48; implicitWidth: 84; on: true; square: md.p?.isPlaying ?? false; icon: md.p?.isPlaying ? "pause" : "play_arrow"; enabled: md.p?.canTogglePlaying ?? false; onClicked: md.p.togglePlaying() }
            Btn { hue: Cover; h: 44; icon: "skip_next"; enabled: md.p?.canGoNext ?? false; onClicked: md.p.next() }
            Item { Layout.fillWidth: true }
            Btn { hue: Cover; h: 44; flat: true; icon: "lyrics"; Accessible.name: "Lyrics"; onClicked: root.bar.dash("media", null) }
          }
        }
      }
    }
  }

  // A row of big buttons with arrow keys, used by the capture menu.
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
  Component { id: session; FramePower { bar: root.bar; focus: true } }
  Component {
    id: capture
    Choices {
      function take(what) { Shots.take(what, 0.6) }      // after the panel has closed
      items: [["screenshot_region", "Area", () => take("area")], ["select_window", "Window", () => take("window")],
        ["screenshot_monitor", "Screen", () => take("screen")], ["colorize", "Colour", () => Sys.sh("sleep 0.6; " + Schema.ACTIONS.find((x) => x.a === "colorPick").cmd)],
        ["text_fields", "Text", () => Sys.grab("text")], ["qr_code_scanner", "QR code", () => Sys.grab("code")], ["music_cast", "Song", () => Sys.listen()]].concat(Recorder.on ? [["stop_circle", "Stop", () => Recorder.stop(), true]]
        : [["videocam", "Record", () => Recorder.start(false, root.bar.screen.name)], ["crop_free", "Record area", () => Recorder.start(true)]])
    }
  }

  // Every workspace with its windows in place.
  Component {
    id: overview
    Item {
      implicitWidth: ws.implicitWidth + 32; implicitHeight: ws.implicitHeight + 32
      Spaces { id: ws; bar: root.bar; anchors.centerIn: parent }
    }
  }
}
