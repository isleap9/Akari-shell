import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets

// The dashboard: Today, Performance and Media.
Item {
  id: root
  required property var bar
  readonly property string tab: Cfg.o.dash
  implicitWidth: 880; implicitHeight: 560
  component Box: Rectangle { radius: 22; color: Theme.card; Layout.fillWidth: true; Layout.fillHeight: true }
  component Small: Txt { step: -2; color: Theme.dim }

  ColumnLayout {
    anchors { fill: parent; margins: 14 }
    spacing: 12
    RowLayout {
      Seg { options: [["today", "Today", "today"], ["perf", "Performance", "speed"], ["media", "Media", "music_note"]]; value: root.tab; onPicked: (v) => Cfg.set("dash", v) }
      Item { Layout.fillWidth: true }
      Btn { visible: Updates.count > 0; icon: "deployed_code_update"; text: Updates.count + (Updates.count === 1 ? " update" : " updates"); onClicked: { root.bar.close(); Updates.install() } }
      Btn { icon: "keyboard_command_key"; Accessible.name: "Keybinds"; onClicked: root.bar.open("keys", null) }
      Btn { icon: "settings"; Accessible.name: "Settings"; onClicked: { root.bar.close(); root.bar.settings() } }
    }
    Loader { Layout.fillWidth: true; Layout.fillHeight: true; sourceComponent: ({ today: today, perf: perf, media: media })[root.tab] ?? today }
  }

  Component {
    id: today
    RowLayout {
      spacing: 10
      SystemClock { id: now; precision: SystemClock.Minutes }
      ColumnLayout {
        Layout.fillWidth: false; Layout.preferredWidth: 440; spacing: 10
        ClippingRectangle {
          Layout.fillWidth: true; implicitHeight: 190; radius: 22; color: Theme.primaryC
          MShape { size: 210; color: Theme.tint(Theme.primaryInk, 0.08); x: parent.width - 150; y: -20 }
          Icon { visible: Weather.ok; name: Weather.icon; on: true; size: 84; color: Theme.primaryInk; anchors { right: parent.right; rightMargin: 22; verticalCenter: parent.verticalCenter } }
          Column {
            x: 22; anchors.verticalCenter: parent.verticalCenter; spacing: 0
            Txt { text: Qt.formatDateTime(now.date, Cfg.o.bar.clock.replace(":ss", "")); font.pixelSize: 58; weight: Font.Bold; color: Theme.primaryInk }
            Txt { text: Qt.formatDate(now.date, "dddd d MMMM"); color: Theme.primaryInk }
            Txt { topPadding: 8; text: Weather.ok ? Weather.now.t + Weather.unit + ", " + Weather.text.toLowerCase() + " in " + Weather.place : Cfg.o.weather.on ? Weather.error : ""; weight: Font.Bold; color: Theme.primaryInk }
          }
        }
        Box { visible: !Weather.ok; Txt { anchors.centerIn: parent; text: Cfg.o.weather.on ? Weather.error || "Getting the weather…" : "Weather is off"; color: Theme.dim } }
        Box {
          visible: Weather.ok; Layout.fillHeight: false; implicitHeight: 118
          ListView {
            anchors { fill: parent; margins: 10 }
            orientation: ListView.Horizontal; clip: true; spacing: 2; model: Weather.hours; boundsBehavior: Flickable.StopAtBounds
            delegate: Column {
              required property var modelData
              required property int index
              width: 54; spacing: 5
              Small { anchors.horizontalCenter: parent.horizontalCenter; text: index ? modelData.h : "Now" }
              Icon { anchors.horizontalCenter: parent.horizontalCenter; name: Weather.iconFor(modelData.code, modelData.day); on: true; color: Theme.accent }
              Txt { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.t + "°"; weight: Font.Bold; step: -1 }
              Small { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.rain >= 20 ? modelData.rain + "%" : ""; color: Theme.third; step: -4 }
            }
          }
        }
        Box {
          visible: Weather.ok
          RowLayout {
            anchors { fill: parent; margins: 10 }
            uniformCellSizes: true
            Repeater {
              model: Weather.days.slice(1, 6)
              Column {
                required property var modelData
                Layout.alignment: Qt.AlignVCenter; Layout.fillWidth: true; spacing: 5
                Small { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDate(new Date(modelData.d + "T12:00"), "ddd") }
                Icon { anchors.horizontalCenter: parent.horizontalCenter; name: Weather.iconFor(modelData.code, true); on: true; size: 28; color: Theme.accent }
                Txt { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.hi + "°"; weight: Font.Bold }
                Small { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.lo + "°" }
              }
            }
          }
        }
      }
      ColumnLayout {
        spacing: 10
        Box { Layout.fillHeight: false; implicitHeight: 344; Cal { anchors { fill: parent; margins: 14 } cell: 38; spacing: 4 } }
        Box {
          RowLayout {
            anchors { fill: parent; margins: 12 }
            spacing: 12
            Ring { size: 62; line: 5; icon: Media.player?.isPlaying ? "pause" : "play_arrow"; ink: Theme.fg; color: Theme.accent; value: (Media.player?.position ?? 0) / Math.max(1, Media.player?.length ?? 1); MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Media.player?.togglePlaying() } }
            ColumnLayout {
              spacing: 0
              Txt { Layout.fillWidth: true; text: Media.player?.trackTitle || "Nothing playing"; weight: Font.Bold }
              Small { Layout.fillWidth: true; text: Media.player?.trackArtist ?? "" }
            }
            Btn { h: 40; flat: true; icon: "skip_previous"; enabled: Media.player?.canGoPrevious ?? false; onClicked: Media.player.previous() }
            Btn { h: 40; flat: true; icon: "skip_next"; enabled: Media.player?.canGoNext ?? false; onClicked: Media.player.next() }
          }
        }
      }
    }
  }

  Component {
    id: perf
    RowLayout {
      spacing: 10
      Component.onCompleted: Perf.users++
      Component.onDestruction: Perf.users--
      readonly property real gb: 1073741824
      function size(b) { return b > 1073741824 ? (b / 1073741824).toFixed(1) + " GB" : Math.round(b / 1048576) + " MB" }
      GridLayout {
        id: cards
        Layout.fillWidth: false; Layout.preferredWidth: 530; columns: 2; columnSpacing: 10; rowSpacing: 10; uniformCellWidths: true; uniformCellHeights: true
        readonly property var model: [
          { icon: "memory", n: "Processor", v: Perf.num("cpu") + "%", s: Perf.v.ctemp ? Perf.v.ctemp + "°C" : "", h: Perf.past.cpu, c: Theme.accent, hot: Perf.num("cpu") >= 90 || Perf.num("ctemp") >= 90 },
          { icon: "developer_board", n: "Graphics", v: Perf.v.gpu === undefined ? "None" : Perf.v.gpu + "%", s: Perf.v.gpu === undefined ? "No readings" : Perf.v.gtemp + "°C  ·  " + size(Perf.num("vram")) + " of " + size(Perf.num("vramt")) + (typeof Perf.v.watt === "number" ? "  ·  " + Math.round(Perf.v.watt) + " W" : ""), h: Perf.past.gpu, c: Theme.third, hot: Perf.num("gtemp") >= 85 },
          { icon: "memory_alt", n: "Memory", v: Math.round(100 * Perf.num("mem") / Math.max(1, Perf.num("memt"))) + "%", s: size(Perf.num("mem")) + " of " + size(Perf.num("memt")), h: Perf.past.mem, c: Theme.accent, hot: Perf.num("mem") / Math.max(1, Perf.num("memt")) >= 0.9 },
          { icon: "swap_vert", n: "Network", v: "↓ " + Perf.rate(Perf.num("down")), s: "↑ " + Perf.rate(Perf.num("up")) + "  ·  " + size(Math.max(0, Perf.num("diskt") - Perf.num("disk"))) + " free on disk", h: Perf.past.down, c: Theme.third, peak: Math.max(131072, ...Perf.past.down) }
        ]
        Repeater {
          model: 4
          Box {
            id: card
            required property int index
            readonly property var d: cards.model[index]
            Graph { anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 12 } height: parent.height - 112; values: card.d.h; peak: card.d.peak ?? 1; color: card.d.hot ? Theme.bad : card.d.c }
            RowLayout {
              anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
              spacing: 12
              MShape { size: 44; color: card.d.hot ? Theme.badC : Theme.secondC; Icon { anchors.centerIn: parent; name: card.d.icon; on: true; color: card.d.hot ? Theme.badInk : Theme.secondInk } }
              ColumnLayout {
                spacing: 0; Layout.fillWidth: true
                Small { Layout.fillWidth: true; text: card.d.n }
                Txt { Layout.fillWidth: true; text: card.d.v; step: 6; weight: Font.Bold }
              }
            }
            Small { x: 16; y: 72; width: parent.width - 32; text: card.d.s }
          }
        }
      }
      Box {
        id: plist
        property string asking: ""
        ColumnLayout {
          anchors { fill: parent; margins: 12 }
          spacing: 4
          RowLayout { Txt { Layout.fillWidth: true; Layout.leftMargin: 6; text: "Busiest apps"; weight: Font.Bold } Btn { h: 32; flat: true; icon: "open_in_new"; Accessible.name: "Open btop"; onClicked: { root.bar.close(); Sys.sh(Cfg.o.apps.terminal + " btop") } } }
          ListView {
            Layout.fillWidth: true; Layout.fillHeight: true; clip: true; spacing: 2
            model: ScriptModel { values: Perf.procs; objectProp: "name" }
            delegate: Rectangle {
              id: pr
              required property var modelData
              readonly property var d: Perf.procs.find((p) => p.name === modelData.name) ?? modelData
              readonly property bool ask: plist.asking === modelData.name
              width: ListView.view.width; height: 38; radius: 12; color: ask ? Theme.badC : prm.hovered ? Theme.high : "transparent"
              HoverHandler { id: prm }
              RowLayout {
                anchors { fill: parent; leftMargin: 10; rightMargin: 4 }
                spacing: 8
                Txt { Layout.fillWidth: true; text: pr.ask ? "End " + pr.d.name + "?" : pr.d.name; step: -1; color: pr.ask ? Theme.badInk : Theme.fg }
                Small { visible: !pr.ask; text: Math.round(pr.d.cpu) + "%"; Layout.preferredWidth: 42; horizontalAlignment: Text.AlignRight }
                Small { visible: !pr.ask; text: size(pr.d.mem); Layout.preferredWidth: 62; horizontalAlignment: Text.AlignRight }
                Btn { h: 30; flat: true; visible: pr.ask; text: "Keep"; ink: Theme.badInk; onClicked: plist.asking = "" }
                Btn { h: 30; flat: !pr.ask; danger: pr.ask; icon: pr.ask ? "" : "close"; text: pr.ask ? "End" : ""; enabled: pr.d.mine; opacity: enabled && (pr.ask || prm.hovered) ? 1 : 0; onClicked: { if (pr.ask) { Sys.sh("kill " + pr.d.pids.join(" ")); plist.asking = "" } else plist.asking = pr.modelData.name } }
              }
            }
          }
        }
      }
    }
  }

  Component {
    id: media
    RowLayout {
      id: md
      readonly property var p: Media.player
      spacing: 10
      Component.onCompleted: { Lyrics.wanted = true; Cava.users++ }
      Component.onDestruction: { Lyrics.wanted = false; Cava.users-- }
      Timer { running: md.p?.isPlaying ?? false; interval: 250; repeat: true; onTriggered: md.p.positionChanged() }
      Box {
        Layout.minimumWidth: 430; Layout.maximumWidth: 430
        ColumnLayout {
          anchors { fill: parent; margins: 18 }
          spacing: 6
          Item {
            Layout.alignment: Qt.AlignHCenter; implicitWidth: 210; implicitHeight: 210
            Item { id: cut; anchors.fill: parent; layer.enabled: true; layer.smooth: true; MShape { anchors.fill: parent; crisp: false; color: Theme.thirdC; turn: plate.turn } }
            MShape { id: plate; anchors.fill: parent; color: Theme.thirdC; NumberAnimation on turn { running: (md.p?.isPlaying ?? false) && Cfg.o.motion.speed > 0; from: 0; to: 360; duration: 30000; loops: Animation.Infinite } }
            Icon { anchors.centerIn: parent; visible: art.status !== Image.Ready; name: "music_note"; size: 72; on: true; color: Theme.thirdInk }
            Image { id: art; anchors.fill: parent; visible: false; layer.enabled: true; source: md.p?.trackArtUrl ?? ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(420, 420) }
            MultiEffect { anchors.fill: parent; visible: art.status === Image.Ready; source: art; maskEnabled: true; maskSource: cut; maskThresholdMin: 0.5; maskSpreadAtMin: 0.3 }
          }
          Row {
            Layout.alignment: Qt.AlignHCenter; Layout.preferredHeight: 44; spacing: 4
            Repeater { model: Cava.count; Rectangle { required property int index; anchors.verticalCenter: parent.verticalCenter; width: 7; height: 6 + 38 * (Cava.bars[index] ?? 0); radius: 3.5; color: index % 2 ? Theme.accent : Theme.third } }
          }
          Txt { Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; text: md.p?.trackTitle || "Nothing playing"; step: 4; weight: Font.Bold }
          Txt { Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; text: md.p?.trackArtist || "Start something in any player"; color: Theme.dim }
          Wave { Layout.fillWidth: true; enabled: md.p?.canSeek ?? false; active: md.p?.isPlaying ?? false; value: (md.p?.position ?? 0) / Math.max(1, md.p?.length ?? 1); onMoved: (v) => md.p.position = v * md.p.length }
          RowLayout {
            Layout.alignment: Qt.AlignHCenter; spacing: 8
            Btn { h: 44; flat: !(md.p?.shuffle ?? false); on: md.p?.shuffle ?? false; icon: "shuffle"; enabled: md.p?.shuffleSupported ?? false; onClicked: md.p.shuffle = !md.p.shuffle }
            Btn { h: 44; icon: "skip_previous"; enabled: md.p?.canGoPrevious ?? false; onClicked: md.p.previous() }
            Btn { h: 52; implicitWidth: 92; on: true; square: md.p?.isPlaying ?? false; icon: md.p?.isPlaying ? "pause" : "play_arrow"; enabled: md.p?.canTogglePlaying ?? false; onClicked: md.p.togglePlaying() }
            Btn { h: 44; icon: "skip_next"; enabled: md.p?.canGoNext ?? false; onClicked: md.p.next() }
            Btn { h: 44; flat: true; icon: "graphic_eq"; Accessible.name: "Next player"; enabled: Media.players.length > 1; onClicked: Media.cycle() }
          }
        }
      }
      Box {
        Txt { visible: !words.visible; anchors.centerIn: parent; width: parent.width - 40; wrapMode: Text.Wrap; horizontalAlignment: Text.AlignHCenter; color: Theme.dim; text: !Cfg.o.media.lyrics ? "Lyrics are off" : !md.p ? "Lyrics show up here" : Lyrics.state === "loading" ? "Looking for lyrics…" : "No synced lyrics for this one" }
        ListView {
          id: words
          visible: Cfg.o.media.lyrics && Lyrics.lines.length > 0
          anchors { fill: parent; margins: 18 }
          clip: true; spacing: 12; model: Lyrics.lines
          // Glide to the line being sung, unless you are scrolling.
          function follow() { if (moving || Lyrics.at < 0) return; glide.stop(); const from = contentY; positionViewAtIndex(Lyrics.at, ListView.Center); glide.to = contentY; contentY = from; glide.start() }
          onCountChanged: Qt.callLater(follow)
          NumberAnimation { id: glide; target: words; property: "contentY"; duration: Theme.ms(420); easing.type: Easing.OutCubic }
          Connections { target: Lyrics; function onAtChanged() { words.follow() } }
          currentIndex: -1
          delegate: Txt {
            required property var modelData
            required property int index
            readonly property bool here: index === Lyrics.at
            width: ListView.view.width; text: modelData.s; wrapMode: Text.Wrap; step: 4
            weight: here ? Font.Bold : Font.Medium; color: here ? Theme.accent : Theme.dim; opacity: here ? 1 : index < Lyrics.at ? 0.6 : 0.85
            Behavior on opacity { NumberAnimation { duration: Theme.ms(220) } }
            MouseArea { anchors.fill: parent; enabled: md.p?.canSeek ?? false; cursorShape: Qt.PointingHandCursor; onClicked: md.p.position = parent.modelData.t }
          }
        }
      }
    }
  }
}
