import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris

// The first tab of the frame's dashboard: weather, you, the clock, a calendar, the system and music.
Item {
  required property var bar
  component Box: Rectangle { radius: 28; color: Theme.card }
  component Mid: Say { horizontalAlignment: Text.AlignHCenter }
  id: td
  implicitWidth: 839; implicitHeight: 129 + month.height
  SystemClock { id: time; precision: Cfg.o.dashboard.showClockSeconds ? SystemClock.Seconds : SystemClock.Minutes }
  Component.onCompleted: Perf.users++
  Component.onDestruction: Perf.users--
  property string up: ""
  FileView { id: upF; path: "/proc/uptime"; onLoaded: { const m = Math.floor(parseFloat(text()) / 60), h = Math.floor(m / 60) % 24, d = Math.floor(m / 1440), s = (n, w) => n + " " + w + (n === 1 ? "" : "s"); td.up = "up " + [d ? s(d, "day") : "", h ? s(h, "hour") : "", d ? "" : s(m % 60, "minute")].filter((x) => x).join(", ") } }
  Timer { interval: 60000; repeat: true; running: true; onTriggered: upF.reload() }

  // weather
  Box {
    width: 275; height: 117; radius: 42
    Row {
      anchors.centerIn: parent; spacing: 20
      Icon { anchors.verticalCenter: parent.verticalCenter; name: Weather.ok ? Weather.icon : "cloud_off"; size: 76; color: Theme.second }
      Column {
        anchors.verticalCenter: parent.verticalCenter; spacing: 4
        Mid { anchors.horizontalCenter: parent.horizontalCenter; text: Weather.ok ? Weather.now.t + Weather.unit : "--"; pt: 28; weight: Font.DemiBold; color: Theme.accent }
        Mid { anchors.horizontalCenter: parent.horizontalCenter; width: Math.min(implicitWidth, 140); wrapMode: Text.WordWrap; maximumLineCount: 2; text: Weather.ok ? Weather.text : "No weather" }
      }
    }
  }
  // you
  Box {
    x: 287; width: 340; height: 117
    Item {
      x: 16; y: 16; width: 308; height: 85
      Item {
        id: me
        x: 26; width: 85; height: 85
        Form { anchors.fill: parent; kind: "pill"; color: Theme.ctl }
        Icon { visible: !Sys.face; anchors.centerIn: parent; name: "person"; on: true; size: 48; color: Theme.dim }
        Item { id: cutF; anchors.fill: parent; visible: false; layer.enabled: true; layer.smooth: true; Form { anchors.fill: parent; crisp: false; kind: "pill"; color: "black" } }
        Image { id: face; anchors.fill: parent; visible: false; cache: false; source: Sys.face; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(170, 170); asynchronous: true }
        MultiEffect { visible: face.status === Image.Ready; anchors.fill: parent; source: face; maskEnabled: true; maskSource: cutF; maskThresholdMin: 0.5; maskSpreadAtMin: 1 }
        // Click to choose another picture.
        Form { visible: !!Sys.face; anchors.fill: parent; kind: "pill"; color: Theme.tint(Theme.bg, 0.6); opacity: fm.containsMouse ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Theme.ms(200) } } }
        Form { anchors.centerIn: parent; size: 40; kind: "circle"; color: Theme.accent; opacity: fm.containsMouse ? 1 : 0; scale: fm.pressed ? 0.9 : fm.containsMouse ? 1 : 0.5; Behavior on opacity { NumberAnimation { duration: Theme.ms(200) } } Behavior on scale { Move { base: 300 } } Icon { anchors.centerIn: parent; name: "person_edit"; on: true; size: 24; color: Theme.ink } }
        MouseArea { id: fm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; Accessible.role: Accessible.Button; Accessible.name: "Change your picture"; onClicked: { bar.close(); Sys.pickFace() } }
      }
      Form { x: 4; size: 46; kind: "gem"; color: Theme.primaryC; ArchLogo { anchors.centerIn: parent; size: 26; color: Theme.primaryInk } }
      Form { id: since; x: 79; y: 47; size: 46; kind: "clam"; color: Theme.thirdC; Icon { anchors.centerIn: parent; name: "history"; size: 24; color: Theme.thirdInk } }
      Say { anchors { left: since.right; leftMargin: 8; verticalCenter: since.verticalCenter } width: 308 - x; text: td.up }
      Rectangle { x: 119; y: 44; width: 10; height: 10; radius: 5; color: Theme.secondC }
      Rectangle { x: 133; y: 33; width: 15; height: 15; radius: 8; color: Theme.secondC }
      Rectangle {
        x: 121; y: 4; width: wm.implicitWidth + 24; height: 36; radius: 18; color: Theme.secondC
        Row {
          id: wm
          anchors.centerIn: parent; spacing: 4
          Icon { name: "select_window"; size: 18; color: Theme.secondInk; anchors.verticalCenter: parent.verticalCenter }
          Say { text: "Hyprland..."; font.italic: true; color: Theme.secondInk; anchors.verticalCenter: parent.verticalCenter }
        }
      }
    }
  }
  // clock
  Box {
    y: 129; width: 110; height: month.height; radius: 16
    Column {
      anchors.centerIn: parent; spacing: -8
      Mid { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDateTime(time.date, Cfg.o.bar.clock.includes("AP") ? "hh AP" : "HH").slice(0, 2); pt: 28; weight: Font.DemiBold; color: Theme.second }
      Mid { anchors.horizontalCenter: parent.horizontalCenter; text: "•••"; pt: 25; color: Theme.accent }
      Mid { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDateTime(time.date, "mm"); pt: 28; weight: Font.DemiBold; color: Theme.second }
      Mid { visible: Cfg.o.dashboard.showClockSeconds; anchors.horizontalCenter: parent.horizontalCenter; text: "•••"; pt: 25; color: Theme.accent }
      Mid { visible: Cfg.o.dashboard.showClockSeconds; anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDateTime(time.date, "ss"); pt: 28; weight: Font.DemiBold; color: Theme.second }
    }
  }
  // calendar
  Box {
    id: month
    property int off: 0
    property int shown: 0
    readonly property date first: new Date(time.date.getFullYear(), time.date.getMonth() + shown, 1)
    readonly property int lead: (first.getDay() - Cfg.o.date.first + 7) % 7
    readonly property int spot: off || shown ? -1 : lead + time.date.getDate() - 1
    readonly property real cw: (width - 32) / 7
    x: 122; y: 129; width: 627 - 122 - 12 - res.width; height: 32 + 36 + 4 + 20 + 4 + 6 * 31 - 3; clip: true
    onOffChanged: flip.restart()
    SequentialAnimation {
      id: flip
      readonly property int dir: month.off > month.shown ? 1 : -1
      property int d: 1
      ScriptAction { script: flip.d = flip.dir }
      ParallelAnimation { NumberAnimation { target: days; property: "opacity"; to: 0; duration: Theme.ms(130) } NumberAnimation { target: days; property: "x"; to: 16 - 28 * flip.d; duration: Theme.ms(130) } }
      ScriptAction { script: { month.shown = month.off; days.x = 16 + 28 * flip.d } }
      ParallelAnimation { NumberAnimation { target: days; property: "opacity"; to: 1; duration: Theme.ms(200) } Move { target: days; property: "x"; to: 16; base: 380 } }
    }
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.MiddleButton; onWheel: (e) => month.off += e.angleDelta.y > 0 ? -1 : 1; onClicked: month.off = 0 }
    RowLayout {
      x: 16; y: 16; width: parent.width - 32; height: 36; spacing: 4
      Pad { tone: "text"; icon: "chevron_left"; size: 20; onClicked: month.off-- }
      Rectangle {
        Layout.fillWidth: true; implicitHeight: 32; radius: 16; color: "transparent"
        Ripple { visible: month.off !== 0; area: mm; ink: Theme.accent }
        Say { anchors.centerIn: parent; text: Qt.formatDate(month.first, "MMMM yyyy"); pt: 14; weight: Font.Medium; color: Theme.accent; opacity: days.opacity }
        MouseArea { id: mm; anchors.fill: parent; hoverEnabled: true; enabled: month.off !== 0; cursorShape: Qt.PointingHandCursor; onClicked: month.off = 0 }
      }
      Pad { tone: "text"; icon: "chevron_right"; size: 20; onClicked: month.off++ }
    }
    Row { x: 16; y: 56; Repeater { model: 7; Mid { required property int index; readonly property int d: (index + Cfg.o.date.first) % 7; width: month.cw; height: 20; text: Qt.formatDate(new Date(2023, 0, 1 + d), "ddd"); weight: Font.Medium; color: d % 6 ? Theme.fg : Theme.third } } }
    Item {
      id: days
      x: 16; y: 80; width: parent.width - 32; height: 186
      Form { visible: month.spot >= 0; size: 36; kind: "sunny"; color: Theme.accent; x: month.cw * (month.spot % 7 + 0.5) - 18; y: Math.floor(month.spot / 7) * 31 - 4 }
      Repeater {
        model: 42
        Item {
          id: day
          required property int index
          readonly property date d: new Date(month.first.getFullYear(), month.first.getMonth(), 1 - month.lead + index)
          readonly property bool here: index === month.spot
          x: month.cw * (index % 7); y: Math.floor(index / 7) * 31; width: month.cw; height: 28
          Say { anchors.centerIn: parent; text: day.d.getDate(); color: day.here ? Theme.ink : day.d.getDay() % 6 ? Theme.dim : Theme.third; opacity: day.d.getMonth() === month.first.getMonth() ? 1 : 0.4 }
          Rectangle { visible: !!Cfg.o.days[Qt.formatDate(day.d, "yyyy-MM-dd")]; width: 4; height: 4; radius: 2; color: day.here ? Theme.ink : Theme.accent; anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom } }
        }
      }
    }
  }
  // processor, memory, storage
  Box {
    id: res
    readonly property real ring: (month.height - 56) / 3
    x: 627 - width; y: 129; width: ring + 32; height: month.height; radius: 16
    Column {
      x: 16; y: 16; spacing: 12
      Repeater {
        model: [["memory", Theme.accent, Perf.num("cpu") / 100], ["memory_alt", Theme.third, Perf.num("mem") / Math.max(1, Perf.num("memt"))], ["hard_disk", Theme.second, Perf.num("disk") / Math.max(1, Perf.num("diskt"))]]
        Turn { required property var modelData; size: res.ring; line: 6; value: modelData[2]; color: modelData[1]; Icon { anchors.centerIn: parent; name: parent.modelData[0]; size: 32; color: parent.modelData[1] } }
      }
    }
  }
  // music
  Box {
    id: song
    readonly property var p: Media.player
    x: 639; width: 200; height: parent.height; radius: 56
    Timer { running: song.p?.isPlaying ?? false; interval: 1000; repeat: true; triggeredOnStart: true; onTriggered: song.p.positionChanged() }
    Turn { anchors.centerIn: art; size: 172; line: 6; from: -180; sweep: 180; wavy: true; moving: song.p?.isPlaying ?? false; value: (song.p?.position ?? 0) / Math.max(1, song.p?.length ?? 1) }
    FrameCover { id: art; x: 34; y: 34; width: 132; height: 132 }
    Column {
      id: words; y: 178; width: parent.width; spacing: 8
      Mid { x: 16; width: 168; text: song.p ? song.p.trackTitle || "Unknown title" : "No media"; pt: 14; weight: Font.Medium; color: Theme.accent }
      Mid { x: 16; width: 168; text: song.p ? song.p.trackAlbum || "Unknown album" : "No media"; color: Theme.line }
      Mid { x: 16; width: 168; text: song.p ? song.p.trackArtist || "Unknown artist" : "No media"; color: Theme.second }
      Item { width: 1; height: 0 }
      FramePlay { x: 16; width: 168 }
    }
    AnimatedImage {
      id: cat
      x: 32; y: words.y + words.height + 8; width: 136; height: parent.height - y - 16; source: Qt.resolvedUrl("art/bongocat.gif"); asynchronous: true
      playing: (song.p?.isPlaying ?? false) && Cfg.o.motion.speed > 0; speed: 0.4; fillMode: Image.PreserveAspectFit
    }
  }
}
