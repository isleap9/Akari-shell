import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Widgets

// The dashboard of the frame bar. Every tab has its own size, and the drawer flows from one to the next.
Item {
  id: root
  required property var bar
  readonly property var tabs: [["today", "dashboard", "Dashboard"], ["media", "queue_music", "Media"], ["perf", "speed", "Performance"], ["weather", "cloud", "Weather"]]
  readonly property int now: Math.max(0, tabs.findIndex((t) => t[0] === Cfg.o.dash))
  implicitWidth: page.implicitWidth + 32; implicitHeight: 84 + page.implicitHeight + 16
  component Box: ClippingRectangle { radius: 18; color: Theme.card }
  component Mid: Txt { horizontalAlignment: Text.AlignHCenter }

  // ---- tabs ----
  Item {
    id: head
    x: 16; y: 10; width: parent.width - 32; height: 60
    Row {
      Repeater {
        model: root.tabs
        Item {
          id: tab
          required property var modelData
          required property int index
          readonly property bool here: index === root.now
          readonly property color ink: here ? Theme.accent : Theme.dim
          width: head.width / root.tabs.length; height: 54
          Rectangle { anchors { fill: parent; leftMargin: 4; rightMargin: 4 } radius: 14; color: "transparent"; Ripple { area: tm; ink: tab.ink } }
          Icon { anchors.horizontalCenter: parent.horizontalCenter; y: 5; name: tab.modelData[1]; on: tab.here; size: 24; color: tab.ink }
          Txt { anchors.horizontalCenter: parent.horizontalCenter; y: 31; text: tab.modelData[2]; weight: tab.here ? Font.Medium : Font.Normal; color: tab.ink }
          MouseArea { id: tm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Cfg.set("dash", tab.modelData[0]); onWheel: (e) => { const n = root.now + (e.angleDelta.y > 0 ? -1 : 1); if (root.tabs[n]) Cfg.set("dash", root.tabs[n][0]) } }
        }
      }
    }
    Rectangle { y: 59; width: parent.width; height: 1; color: Theme.faint }
    Item {
      clip: true; y: 56; height: 3; width: 84
      x: head.width / root.tabs.length * (root.now + 0.5) - width / 2
      Behavior on x { Move { base: 440 } }
      Rectangle { width: parent.width; height: 6; radius: 3; color: Theme.accent }
    }
  }

  Loader {
    id: page
    anchors.horizontalCenter: parent.horizontalCenter; y: 84
    sourceComponent: [today, media, perf, sky][root.now]
    onLoaded: show.restart()
    NumberAnimation { id: show; target: page; property: "opacity"; from: 0; to: 1; duration: Theme.ms(260); easing.type: Easing.OutCubic }
  }

  // ---- first tab ----
  Component {
    id: today
    Item {
      id: td
      implicitWidth: 840; implicitHeight: 408
      SystemClock { id: time; precision: SystemClock.Minutes }
      Component.onCompleted: Perf.users++
      Component.onDestruction: Perf.users--
      property string os: "Linux"
      property string up: ""
      property string face: ""
      FileView { path: Cfg.home + "/.face"; printErrors: false; onLoaded: td.face = "file://" + path }
      FileView { path: "/etc/os-release"; onLoaded: td.os = /^PRETTY_NAME="?([^"\n]*)/m.exec(text())?.[1] ?? "Linux" }
      FileView { id: upF; path: "/proc/uptime"; onLoaded: { const m = Math.floor(parseFloat(text()) / 60), h = Math.floor(m / 60) % 24, d = Math.floor(m / 1440); td.up = "up " + (d ? d + (d > 1 ? " days, " : " day, ") : "") + (h ? h + (h > 1 ? " hours, " : " hour, ") : "") + m % 60 + " min" } }
      Timer { interval: 60000; repeat: true; running: true; onTriggered: upF.reload() }

      Box {
        width: 250; height: 126
        Row {
          anchors.centerIn: parent; spacing: 22
          Icon { anchors.verticalCenter: parent.verticalCenter; name: Weather.ok ? Weather.icon : "cloud_off"; size: 76; color: Theme.second }
          Column {
            anchors.verticalCenter: parent.verticalCenter; spacing: 4
            Mid { width: Math.max(implicitWidth, 70); text: Weather.ok ? Weather.now.t + Weather.unit : "--"; font.pixelSize: 32; weight: Font.Medium; color: Theme.accent }
            Mid { width: Math.min(96, Math.max(70, implicitWidth)); text: Weather.ok ? Weather.text : "No weather"; step: -1 }
          }
        }
      }
      Box {
        x: 262; width: 366; height: 126
        ClippingRectangle {
          id: face
          x: 16; anchors.verticalCenter: parent.verticalCenter; width: 94; height: 94; radius: 47; color: Theme.primaryC
          Txt { anchors.centerIn: parent; visible: pic.status !== Image.Ready; text: (Quickshell.env("USER") ?? "?").charAt(0).toUpperCase(); font.pixelSize: 42; weight: Font.Bold; color: Theme.primaryInk }
          Image { id: pic; anchors.fill: parent; source: td.face; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(188, 188); asynchronous: true }
        }
        Column {
          anchors { left: face.right; leftMargin: 22; right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
          spacing: 14
          Repeater {
            model: [["", td.os, Theme.accent], ["select_window_2", "Hyprland", Theme.second], ["timer", td.up, Theme.third]]
            Row {
              required property var modelData
              spacing: 10
              ArchLogo { visible: !parent.modelData[0]; size: 18; color: parent.modelData[2]; anchors.verticalCenter: parent.verticalCenter }
              Icon { visible: parent.modelData[0]; name: parent.modelData[0]; on: true; size: 18; color: parent.modelData[2]; anchors.verticalCenter: parent.verticalCenter }
              Txt { text: ":   " + parent.modelData[1]; width: Math.min(implicitWidth, 190) }
            }
          }
        }
      }
      Box {
        y: 138; width: 110; height: 270
        Column {
          anchors.centerIn: parent; spacing: 2
          Mid { width: 90; text: Qt.formatDateTime(time.date, Cfg.o.bar.clock.includes("AP") ? "hh AP" : "HH").slice(0, 2); font.pixelSize: 40; weight: Font.Medium; color: Theme.second }
          Row { anchors.horizontalCenter: parent.horizontalCenter; spacing: 5; Repeater { model: 3; Rectangle { width: 8; height: 8; radius: 4; color: Theme.accent } } }
          Mid { width: 90; text: Qt.formatDateTime(time.date, "mm"); font.pixelSize: 40; weight: Font.Medium; color: Theme.second }
          Mid { width: 90; topPadding: 14; text: Qt.formatDate(time.date, "ddd, d"); weight: Font.Medium; color: Theme.third }
        }
      }
      Box {
        id: month
        property int off: 0
        readonly property date first: new Date(time.date.getFullYear(), time.date.getMonth() + off, 1)
        x: 122; y: 138; width: 380; height: 270
        MouseArea { anchors.fill: parent; onWheel: (e) => month.off += e.angleDelta.y > 0 ? -1 : 1; onClicked: month.off = 0 }
        Txt { visible: month.off !== 0; anchors { right: parent.right; bottom: parent.bottom; margins: 8 } text: Qt.formatDate(month.first, "MMM yyyy"); step: -4; weight: Font.Bold; color: Theme.accent }
        Grid {
          x: 12; y: 14; columns: 7
          Repeater {
            model: 49
            Item {
              id: day
              required property int index
              readonly property bool title: index < 7
              readonly property int lead: (month.first.getDay() - Cfg.o.date.first + 7) % 7
              readonly property date d: new Date(month.first.getFullYear(), month.first.getMonth(), 1 - lead + index - 7)
              readonly property bool here: !title && d.toDateString() === time.date.toDateString()
              readonly property bool other: !title && d.getMonth() !== month.first.getMonth()
              width: 356 / 7; height: 34.5
              Rectangle { visible: day.here; anchors.centerIn: parent; width: 31; height: 31; radius: 16; color: Theme.accent }
              Txt { anchors.centerIn: parent; text: day.title ? Qt.formatDate(new Date(2023, 0, 1 + Cfg.o.date.first + day.index), "ddd") : day.d.getDate(); weight: day.title ? Font.Medium : Font.Normal; color: day.here ? Theme.ink : day.other ? Theme.dim : Theme.fg; opacity: day.other ? 0.6 : 1 }
              Rectangle { visible: !day.title && !!Cfg.o.days[Qt.formatDate(day.d, "yyyy-MM-dd")]; width: 4; height: 4; radius: 2; color: day.here ? Theme.ink : Theme.third; anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 2 } }
            }
          }
        }
      }
      Box {
        x: 514; y: 138; width: 114; height: 270
        Row {
          anchors.centerIn: parent; spacing: 13
          Repeater {
            model: [["memory", Theme.accent, Perf.num("cpu") / 100], ["memory_alt", Theme.second, Perf.num("mem") / Math.max(1, Perf.num("memt"))], ["hard_disk", Theme.third, Perf.num("disk") / Math.max(1, Perf.num("diskt"))]]
            Column {
              id: res
              required property var modelData
              spacing: 9
              Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter; width: 10; height: 210; radius: 5; color: Theme.high
                Rectangle { anchors.bottom: parent.bottom; width: 10; radius: 5; color: res.modelData[1]; height: 10 + 200 * Math.min(1, res.modelData[2]); Behavior on height { NumberAnimation { duration: Theme.ms(500); easing.type: Easing.OutCubic } } }
              }
              Icon { name: res.modelData[0]; size: 19; color: res.modelData[1] }
            }
          }
        }
      }
      Box {
        id: song
        readonly property var p: Media.player
        x: 640; width: 200; height: 408
        Component.onCompleted: Cava.users++
        Component.onDestruction: Cava.users--
        Timer { running: song.p?.isPlaying ?? false; interval: 1000; repeat: true; onTriggered: song.p.positionChanged() }
        Turn { x: 15; y: 16; width: 170; height: 170; line: 6; from: 180; sweep: 180; value: (song.p?.position ?? 0) / Math.max(1, song.p?.length ?? 1); color: Theme.accent }
        Cover { x: 30; y: 31; width: 140; height: 140 }
        Column {
          x: 12; y: 190; width: parent.width - 24; spacing: 8
          Mid { width: parent.width; text: song.p?.trackTitle || "No media"; color: Theme.accent }
          Mid { width: parent.width; text: song.p?.trackAlbum || " "; step: -2; color: Theme.dim }
          Mid { width: parent.width; text: song.p?.trackArtist || "Nothing playing"; color: Theme.second; step: -1 }
          Row {
            anchors.horizontalCenter: parent.horizontalCenter
            Btn { h: 38; flat: true; ink: Theme.fg; icon: "skip_previous"; enabled: song.p?.canGoPrevious ?? false; onClicked: song.p.previous() }
            Btn { h: 38; flat: true; ink: Theme.fg; icon: song.p?.isPlaying ? "pause" : "play_arrow"; enabled: song.p?.canTogglePlaying ?? false; onClicked: song.p.togglePlaying() }
            Btn { h: 38; flat: true; ink: Theme.fg; icon: "skip_next"; enabled: song.p?.canGoNext ?? false; onClicked: song.p.next() }
          }
        }
        Row {
          anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 16 }
          spacing: 5; height: 64
          Repeater { model: 16; Rectangle { required property int index; anchors.bottom: parent.bottom; width: 5; radius: 2.5; height: 5 + 57 * Math.min(1, Cava.bars[index * 2] ?? 0); color: index % 3 ? Theme.accent : Theme.third } }
        }
      }
    }
  }

  // An arc with a track behind it.
  component Turn: Shape {
    id: turn
    property real line: 8
    property real from: 180
    property real sweep: 180
    property real value: 0
    property color color: Theme.accent
    property color track: Theme.secondC
    property real shown: Math.max(0.001, Math.min(1, value))
    Behavior on shown { NumberAnimation { duration: Theme.ms(500); easing.type: Easing.OutCubic } }
    preferredRendererType: Shape.CurveRenderer
    ShapePath { fillColor: "transparent"; strokeColor: turn.track; strokeWidth: turn.line; capStyle: ShapePath.RoundCap; PathAngleArc { centerX: turn.width / 2; centerY: turn.height / 2; radiusX: (turn.width - turn.line) / 2; radiusY: radiusX; startAngle: turn.from; sweepAngle: turn.sweep } }
    ShapePath { fillColor: "transparent"; strokeColor: turn.color; strokeWidth: turn.line; capStyle: ShapePath.RoundCap; PathAngleArc { centerX: turn.width / 2; centerY: turn.height / 2; radiusX: (turn.width - turn.line) / 2; radiusY: radiusX; startAngle: turn.from; sweepAngle: turn.sweep * turn.shown } }
  }
  component Cover: ClippingRectangle {
    radius: width / 2; color: Theme.high
    Icon { anchors.centerIn: parent; name: "art_track"; size: parent.width * 0.4; color: Theme.dim }
    Image { anchors.fill: parent; source: Media.player?.trackArtUrl ?? ""; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(360, 360); asynchronous: true }
  }

  // ---- media ----
  Component {
    id: media
    Item {
      id: md
      readonly property var p: Media.player
      readonly property bool words: Cfg.o.media.lyrics && Lyrics.lines.length > 0
      function clock(s) { s = Math.max(0, Math.floor(s || 0)); return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0") }
      implicitWidth: 900; implicitHeight: 320
      Component.onCompleted: { Lyrics.wants++; Cava.users++ }
      Component.onDestruction: { Lyrics.wants--; Cava.users-- }
      Timer { running: md.p?.isPlaying ?? false; interval: 250; repeat: true; onTriggered: md.p.positionChanged() }
      Item {
        id: disc
        x: 20; anchors.verticalCenter: parent.verticalCenter; width: 280; height: 280
        Repeater {
          model: 64
          Item {
            required property int index
            // The spectrum runs down both sides, so the ring closes without a jump.
            readonly property real v: Math.min(1, Cava.bars[index < 32 ? index : 63 - index] ?? 0)
            anchors.centerIn: parent; rotation: index * 360 / 64
            Rectangle { x: -2.5; y: -92 - height; width: 5; radius: 2.5; height: 7 + 38 * parent.v; color: Theme.accent }
          }
        }
        Cover { anchors.centerIn: parent; width: 168; height: 168 }
      }
      Column {
        anchors.verticalCenter: parent.verticalCenter; x: 320; width: 270; spacing: 8
        Mid { width: parent.width; text: md.p?.trackTitle || "No media"; step: 2; weight: Font.Medium; color: Theme.accent }
        Mid { width: parent.width; visible: text; text: md.p?.trackAlbum ?? ""; step: -1; color: Theme.dim }
        Mid { width: parent.width; text: md.p?.trackArtist || "Play something to see it here"; color: Theme.second }
        Row {
          anchors.horizontalCenter: parent.horizontalCenter; spacing: 8
          Btn { h: 42; anchors.verticalCenter: parent.verticalCenter; flat: true; ink: Theme.fg; icon: "skip_previous"; enabled: md.p?.canGoPrevious ?? false; onClicked: md.p.previous() }
          Btn { h: 48; on: true; square: md.p?.isPlaying ?? false; icon: md.p?.isPlaying ? "pause" : "play_arrow"; enabled: md.p?.canTogglePlaying ?? false; onClicked: md.p.togglePlaying() }
          Btn { h: 42; anchors.verticalCenter: parent.verticalCenter; flat: true; ink: Theme.fg; icon: "skip_next"; enabled: md.p?.canGoNext ?? false; onClicked: md.p.next() }
        }
        Slide { width: parent.width; h: 10; enabled: md.p?.canSeek ?? false; value: (md.p?.position ?? 0) / Math.max(1, md.p?.length ?? 1); onMoved: (v) => md.p.position = v * md.p.length }
        Item { width: parent.width; height: 16; Txt { text: md.clock(md.p?.position); step: -2; color: Theme.dim } Txt { anchors.right: parent.right; text: md.clock(md.p?.length); step: -2; color: Theme.dim } }
        Row {
          anchors.horizontalCenter: parent.horizontalCenter; spacing: 6
          Btn { h: 34; flat: true; icon: "shuffle"; ink: md.p?.shuffle ? Theme.accent : Theme.dim; enabled: md.p?.shuffleSupported ?? false; onClicked: md.p.shuffle = !md.p.shuffle }
          Btn { h: 34; visible: !!md.p; text: md.p?.identity ?? ""; icon: "swap_horiz"; enabled: Media.players.length > 1; onClicked: Media.cycle() }
          Btn { h: 34; flat: true; icon: "close"; enabled: md.p?.canQuit ?? false; onClicked: md.p.quit() }
        }
      }
      Item {
        x: 616; width: 270; height: parent.height
        Column {
          visible: !md.words; anchors.centerIn: parent; spacing: 10; width: parent.width
          Icon { anchors.horizontalCenter: parent.horizontalCenter; name: "lyrics"; size: 54; color: Theme.dim }
          Mid { width: parent.width; wrapMode: Text.Wrap; color: Theme.dim; text: !Cfg.o.media.lyrics ? "Lyrics are off" : Lyrics.state === "loading" ? "Looking for lyrics…" : "No lyrics" }
        }
        ListView {
          id: verse
          visible: md.words; anchors { fill: parent; topMargin: 8; bottomMargin: 8 }
          clip: true; spacing: 10; model: Lyrics.lines; currentIndex: -1
          function follow() { if (moving || Lyrics.at < 0) return; glide.stop(); const was = contentY; positionViewAtIndex(Lyrics.at, ListView.Center); glide.to = contentY; contentY = was; glide.start() }
          onCountChanged: Qt.callLater(follow)
          NumberAnimation { id: glide; target: verse; property: "contentY"; duration: Theme.ms(420); easing.type: Easing.OutCubic }
          Connections { target: Lyrics; function onAtChanged() { verse.follow() } }
          delegate: Mid {
            required property var modelData
            required property int index
            readonly property bool here: index === Lyrics.at
            width: ListView.view.width; text: modelData.s; wrapMode: Text.Wrap; step: here ? 1 : 0; weight: here ? Font.Bold : Font.Normal; color: here ? Theme.accent : Theme.dim; opacity: here ? 1 : 0.7
            MouseArea { anchors.fill: parent; enabled: md.p?.canSeek ?? false; cursorShape: Qt.PointingHandCursor; onClicked: md.p.position = parent.modelData.t }
          }
        }
      }
    }
  }

  // ---- performance ----
  component Dial: Item {
    id: dial
    property string big
    property string label
    property string side
    property string sideLabel
    property real one: 0
    property real two: 0
    implicitHeight: implicitWidth
    readonly property bool hot: one >= 0.9
    Turn { anchors.fill: parent; line: dial.width / 22; from: 45; sweep: 172; value: dial.one; color: dial.hot ? Theme.bad : Theme.accent; track: Theme.primaryC }
    Turn { anchors.fill: parent; line: dial.width / 22; from: 232; sweep: 128; value: dial.two; color: Theme.second; track: Theme.secondC }
    Column {
      anchors.centerIn: parent
      Mid { width: dial.width * 0.8; text: dial.big; font.pixelSize: dial.width / 5.6 }
      Mid { width: dial.width * 0.8; text: dial.label; step: dial.width > 220 ? 0 : -1; color: Theme.dim }
    }
    Column {
      x: dial.width * 0.97 - width / 2; y: dial.height * 0.57
      Mid { width: 70; text: dial.side }
      Mid { width: 70; text: dial.sideLabel; step: -2; color: Theme.dim }
    }
  }
  Component {
    id: perf
    Item {
      id: pf
      implicitWidth: 850; implicitHeight: 280
      Component.onCompleted: Perf.users++
      Component.onDestruction: Perf.users--
      function gib(b) { return (b / 1073741824).toFixed(b < 107374182400 ? 1 : 0) + "GiB" }
      readonly property bool card: Perf.v.gpu !== undefined
      Row {
        anchors.centerIn: parent; anchors.horizontalCenterOffset: -14; spacing: 58
        Dial { implicitWidth: 200; anchors.verticalCenter: parent.verticalCenter; big: pf.card ? Math.round(Perf.num("gtemp")) + "°C" : Perf.v.memt ? "None" : "--"; label: "GPU temp"; side: Math.round(Perf.num("gpu")) + "%"; sideLabel: "Usage"; one: Perf.num("gtemp") / 100; two: Perf.num("gpu") / 100 }
        Dial { implicitWidth: 250; big: Perf.v.ctemp ? Math.round(Perf.num("ctemp")) + "°C" : "--"; label: "CPU temp"; side: Perf.num("cpu") + "%"; sideLabel: "Usage"; one: Perf.num("ctemp") / 100; two: Perf.num("cpu") / 100 }
        Dial { implicitWidth: 200; anchors.verticalCenter: parent.verticalCenter; big: pf.gib(Perf.num("mem")); label: "Memory"; side: pf.gib(Perf.num("disk")); sideLabel: "Storage"; one: Perf.num("mem") / Math.max(1, Perf.num("memt")); two: Perf.num("disk") / Math.max(1, Perf.num("diskt")) }
      }
    }
  }

  // ---- weather ----
  Component {
    id: sky
    Item {
      implicitWidth: 840; implicitHeight: 396
      Mid { visible: !Weather.ok; anchors.centerIn: parent; width: 400; wrapMode: Text.Wrap; color: Theme.dim; text: Cfg.o.weather.on ? Weather.error || "Getting the weather…" : "Weather is off" }
      Box {
        visible: Weather.ok; width: 840; height: 130
        Row {
          x: 28; anchors.verticalCenter: parent.verticalCenter; spacing: 24
          Icon { anchors.verticalCenter: parent.verticalCenter; name: Weather.icon; size: 84; color: Theme.second }
          Column { anchors.verticalCenter: parent.verticalCenter; Txt { text: Weather.ok ? Weather.now.t + Weather.unit : ""; font.pixelSize: 44; weight: Font.Medium; color: Theme.accent } Txt { text: Weather.text } }
        }
        Column { anchors { right: parent.right; rightMargin: 28; verticalCenter: parent.verticalCenter } spacing: 4; Txt { anchors.right: parent.right; text: Weather.place; step: 4; weight: Font.Medium } Txt { anchors.right: parent.right; text: Qt.formatDate(new Date(), "dddd d MMMM"); color: Theme.dim } }
      }
      Box {
        visible: Weather.ok; y: 142; width: 840; height: 122
        ListView {
          anchors { fill: parent; margins: 12 }
          orientation: ListView.Horizontal; clip: true; model: Weather.hours; boundsBehavior: Flickable.StopAtBounds
          delegate: Column {
            required property var modelData
            required property int index
            width: 68; spacing: 6
            Mid { width: 68; text: parent.index ? parent.modelData.h : "Now"; step: -2; color: Theme.dim }
            Icon { anchors.horizontalCenter: parent.horizontalCenter; name: Weather.iconFor(parent.modelData.code, parent.modelData.day); size: 30; color: Theme.accent }
            Mid { width: 68; text: parent.modelData.t + "°"; weight: Font.Medium }
          }
        }
      }
      Row {
        id: week
        readonly property var days: Weather.days.slice(1, 7)
        visible: Weather.ok; y: 276; spacing: 12
        Repeater {
          model: week.days
          Box {
            required property var modelData
            required property int index
            width: (840 - 12 * (week.days.length - 1)) / week.days.length; height: 120
            Column {
              anchors.centerIn: parent; spacing: 6
              Mid { width: 110; text: Qt.formatDate(new Date(modelData.d + "T12:00"), "ddd d"); step: -1; color: Theme.dim }
              Icon { anchors.horizontalCenter: parent.horizontalCenter; name: Weather.iconFor(modelData.code, true); size: 32; color: Theme.third }
              Mid { width: 110; text: modelData.hi + "° / " + modelData.lo + "°"; weight: Font.Medium }
            }
          }
        }
      }
    }
  }
}
