import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris

// The Media tab of the frame's dashboard: the cover in a ring of sound, controls and lyrics.
Item {
  required property var bar
  component Box: Rectangle { radius: 28; color: Theme.card }
  component Mid: Say { horizontalAlignment: Text.AlignHCenter }
  id: md
  readonly property var p: Media.player
  readonly property bool playing: p?.isPlaying ?? false
  function clock(s) { s = Math.max(0, Math.floor(s || 0)); const h = Math.floor(s / 3600), m = Math.floor(s % 3600 / 60); return (h ? h + ":" + String(m).padStart(2, "0") : m) + ":" + String(s % 60).padStart(2, "0") }
  implicitWidth: 1000; implicitHeight: 320
  Component.onCompleted: { Lyrics.wants++; Cava.users++ }
  Component.onDestruction: { Lyrics.wants--; Cava.users-- }
  Timer { running: md.playing; interval: 250; repeat: true; onTriggered: md.p.positionChanged() }

  // Faint shapes that drift behind everything while music plays.
  Item {
    anchors.fill: parent; clip: true
    Repeater {
      id: drift
      model: 14
      Form {
        required property int index
        property real vx: (4 + Math.random() * 14) * (Math.random() < 0.5 ? -1 : 1)
        property real vy: (4 + Math.random() * 14) * (Math.random() < 0.5 ? -1 : 1)
        property real vr: Math.random() * 24 - 12
        readonly property int tint: Math.floor(Math.random() * 4)
        size: 36 + index / 14 * 88; kind: ["circle", "cookie4", "cookie6", "cookie7", "cookie9", "cookie12", "sunny", "clover4", "pentagon", "gem"][Math.floor(Math.random() * 10)]
        color: [Theme.primaryC, Theme.secondC, Theme.thirdC, Theme.faint][tint]
        opacity: (Theme.dark ? [0.16, 0.16, 0.04, 0.16] : [0.34, 0.34, 0.08, 0.2])[tint] * 1.5
        Component.onCompleted: { x = Math.random() * (1000 - size); y = Math.random() * (320 - size); rotation = Math.random() * 360 }
      }
    }
    FrameAnimation {
      running: md.playing && visible && Cfg.o.motion.speed > 0
      onTriggered: { for (let i = 0; i < drift.count; i++) {
        const s = drift.itemAt(i)
        if (!s) continue
        s.x += s.vx * frameTime; s.y += s.vy * frameTime; s.rotation += s.vr * frameTime
        if (s.x + s.width < 0) s.x = 1000; else if (s.x > 1000) s.x = -s.width
        if (s.y + s.height < 0) s.y = 320; else if (s.y > 320) s.y = -s.height
      } }
    }
  }
  // The cover in a ring of sound.
  Item {
    x: 16; y: 16; width: 300; height: 288
    FrameCover { id: disc; anchors.centerIn: parent; width: 200; height: 200; kind: "cookie9" }
    Repeater {
      model: 60
      Item {
        required property int index
        // The spectrum runs down both sides, so the ring closes without a jump.
        readonly property real v: Math.max(0.01, Math.min(1, Cava.bars[Math.floor((index < 30 ? index : 59 - index) * (Cava.count - 1) / 29)] ?? 0))
        anchors.centerIn: parent; rotation: index * 6
        Rectangle { x: -2; y: -disc.shape.reach(parent.index * 6) - 12 - height; width: 4; radius: 2; height: 4 + 38 * parent.v; color: Theme.accent }
      }
    }
  }
  Column {
    visible: !md.p; x: 344; width: 628; anchors.verticalCenter: parent.verticalCenter; spacing: 8
    Form { anchors.horizontalCenter: parent.horizontalCenter; size: 120; kind: "clam"; color: Theme.primaryC; Icon { anchors.centerIn: parent; name: "queue_music"; size: 64; color: Theme.primaryInk } }
    Mid { width: parent.width; text: "Nothing playing"; pt: 28; weight: Font.Medium }
    Mid { width: parent.width; text: "Play something for it to show up here!"; pt: 16; color: Theme.dim }
  }
  ColumnLayout {
    visible: !!md.p; x: 344; width: 312; anchors.verticalCenter: parent.verticalCenter; spacing: 4
    Say { Layout.fillWidth: true; text: md.p?.trackTitle ?? ""; pt: 22; weight: Font.Medium }
    Say { Layout.fillWidth: true; text: md.p?.trackArtist || "Unknown artist"; pt: 16; weight: Font.Medium; color: Theme.dim }
    Say { Layout.fillWidth: true; text: md.p?.trackAlbum || "Unknown album"; pt: 16; weight: Font.Medium; color: Theme.second }
    RowLayout {
      Layout.topMargin: 32; Layout.fillWidth: true; spacing: 8
      Mid { Layout.preferredWidth: end.implicitWidth; text: md.clock(md.p?.position); weight: Font.Medium; color: Theme.dim }
      Swell { id: seek; Layout.fillWidth: true; wavy: true; moving: md.playing; live: false; enabled: md.p?.canSeek ?? false; value: (md.p?.position ?? 0) / Math.max(1, md.p?.length ?? 1); onMoved: (v) => md.p.position = v * md.p.length }
      Mid { id: end; text: md.clock(md.p?.length); weight: Font.Medium; color: Theme.dim }
    }
    RowLayout {
      Layout.topMargin: 20; Layout.fillWidth: true; spacing: 4
      Pad { Layout.preferredHeight: 48; implicitWidth: 43; tone: "tonal"; icon: "shuffle"; on: md.p?.shuffle ?? false; enabled: md.p?.shuffleSupported ?? false; onClicked: md.p.shuffle = !md.p.shuffle }
      FramePlay { Layout.fillWidth: true; size: 32 }
      Pad { Layout.preferredHeight: 48; implicitWidth: 43; tone: "tonal"; icon: md.p?.loopState === MprisLoopState.Track ? "repeat_one" : "repeat"; on: !!md.p && md.p.loopSupported && md.p.loopState !== MprisLoopState.None; enabled: md.p?.loopSupported ?? false; onClicked: md.p.loopState = md.p.loopState === MprisLoopState.None ? MprisLoopState.Track : md.p.loopState === MprisLoopState.Track ? MprisLoopState.Playlist : MprisLoopState.None }
    }
  }
  // Lyrics, and which player.
  Item {
    visible: !!md.p; x: 696; y: 16; width: 288; height: 288
    Row { spacing: 12; Icon { name: "lyrics"; size: 24; anchors.verticalCenter: parent.verticalCenter } Say { text: "Lyrics"; pt: 16; weight: Font.Medium } }
    Column {
      visible: !verse.visible; anchors.centerIn: parent; spacing: 8
      Icon { anchors.horizontalCenter: parent.horizontalCenter; name: Lyrics.state === "loading" ? "hourglass_empty" : "sentiment_sad"; size: 64; color: Theme.line }
      Mid { text: !Cfg.o.media.lyrics ? "Lyrics are off" : Lyrics.state === "loading" ? "Loading lyrics..." : "No lyrics found"; pt: 16; weight: Font.Medium; color: Theme.line }
    }
    ListView {
      id: verse
      visible: Cfg.o.media.lyrics && Lyrics.lines.length > 0
      y: 26; width: parent.width; height: 214; clip: true; spacing: 8; model: Lyrics.lines; currentIndex: -1
      function follow() { if (moving || Lyrics.at < 0) return; glide.stop(); const was = contentY; positionViewAtIndex(Lyrics.at, ListView.Center); glide.to = contentY; contentY = was; glide.start() }
      onCountChanged: Qt.callLater(follow)
      NumberAnimation { id: glide; target: verse; property: "contentY"; duration: Theme.ms(600); easing.type: Easing.OutCubic }
      Connections { target: Lyrics; function onAtChanged() { verse.follow() } }
      delegate: Say {
        required property var modelData
        required property int index
        readonly property bool here: index === Lyrics.at
        readonly property real at: y - verse.contentY + height / 2
        width: ListView.view.width; text: modelData.s || ". . ."; wrapMode: Text.Wrap; pt: 14; color: here ? Theme.accent : lh.hovered ? Theme.fg : Theme.line
        opacity: Math.max(0, Math.min(1, Math.min(at, verse.height - at) / 24))
        Behavior on color { ColorAnimation { duration: Theme.ms(300) } }
        HoverHandler { id: lh; cursorShape: Qt.PointingHandCursor }
        TapHandler { enabled: md.p?.canSeek ?? false; onTapped: md.p.position = parent.modelData.t }
      }
    }
    Split {
      anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
      icon: "animated_images"; text: md.p?.identity ?? "No players"; least: 250; most: 250
      items: Media.players.map((x) => [x === md.p ? "check" : "music_note", x.identity, () => Media.picked = x, x === md.p])
      onClicked: if (md.p?.canRaise) { md.p.raise(); bar.close() }
    }
  }
}
