import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import qs.core
import qs.services
import qs.ui

// The Media tab of the frame's dashboard: the cover in a ring of sound, controls and lyrics.
Item {
  required property var bar
  component Box: Rectangle { radius: 28; color: Theme.card }
  component Mid: Say { horizontalAlignment: Text.AlignHCenter }
  id: md
  readonly property var p: Media.player
  readonly property bool playing: p?.isPlaying ?? false
  function clock(s) { s = Math.max(0, Math.floor(s || 0)); const h = Math.floor(s / 3600), m = Math.floor(s % 3600 / 60); return (h ? h + ":" + String(m).padStart(2, "0") : m) + ":" + String(s % 60).padStart(2, "0") }
  // Per-app volume: the player's PipeWire stream when there is one (Chrome ignores MPRIS Volume),
  // and MPRIS volume only as a fallback.
  function norm(s) { return String(s ?? "").toLowerCase().replace(/[^a-z0-9]/g, "") }
  readonly property var appStreams: {
    if (!p) return []
    const keys = [p.desktopEntry, p.identity].map(md.norm).filter((k) => k)
    if (!keys.length) return []
    let best = 0, out = []
    for (const s of Sys.streams) {
      if (!s.audio) continue
      const pr = s.properties ?? {}
      const vals = [pr["application.name"], pr["application.icon-name"], pr["application.process.binary"], s.name].map(md.norm).filter((v) => v)
      let score = 0
      for (const k of keys) for (const v of vals) {
        if (k === v) score = Math.max(score, 3)
        else if (k.length >= 4 && v.length >= 4 && (k.includes(v) || v.includes(k))) score = Math.max(score, 2)
      }
      if (score > best) { best = score; out = [s] }
      else if (score && score === best) out.push(s)
    }
    return out
  }
  readonly property bool viaPw: appStreams.length > 0
  readonly property bool viaMpris: !viaPw && (p?.volumeSupported ?? false)
  readonly property bool canVolume: viaPw || viaMpris
  readonly property real appVolume: viaPw ? appStreams.reduce((a, s) => a + (s.audio?.volume ?? 0), 0) / appStreams.length : viaMpris ? (p?.volume ?? 0) : 0
  readonly property bool appMuted: viaPw && appStreams.some((s) => s.audio?.muted)
  function setAppVolume(v) {
    if (viaPw) for (const s of appStreams) if (s.audio) { s.audio.muted = false; s.audio.volume = v }
    else if (viaMpris && p) p.volume = v
  }
  implicitWidth: 1000; implicitHeight: 320
  Component.onCompleted: { Lyrics.wants++; Cava.users++ }
  Component.onDestruction: { Lyrics.wants--; Cava.users-- }
  Timer { running: md.playing; interval: 250; repeat: true; onTriggered: md.p.positionChanged() }

  // Faint shapes that drift behind everything while music plays.
  MediaBackdrop { anchors.fill: parent; playing: md.playing }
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
        Rectangle { x: -2; y: -disc.shape.reach(parent.index * 6) - 12 - height; width: 4; radius: 2; height: 4 + 38 * parent.v; color: Cover.accent }
      }
    }
  }
  Column {
    visible: !md.p; x: 344; width: 628; anchors.verticalCenter: parent.verticalCenter; spacing: 8
    Form { anchors.horizontalCenter: parent.horizontalCenter; size: 120; kind: "clam"; color: Cover.primaryC; Icon { anchors.centerIn: parent; name: "queue_music"; size: 64; color: Cover.primaryInk } }
    Mid { width: parent.width; text: "Nothing playing"; pt: 28; weight: Font.Medium }
    Mid { width: parent.width; text: "Play something for it to show up here!"; pt: 16; color: Theme.dim }
  }
  ColumnLayout {
    visible: !!md.p; x: 344; width: 312; anchors.verticalCenter: parent.verticalCenter; spacing: 4
    Say { Layout.fillWidth: true; text: md.p?.trackTitle ?? ""; pt: 22; weight: Font.Medium }
    Say { Layout.fillWidth: true; text: md.p?.trackArtist || "Unknown artist"; pt: 16; weight: Font.Medium; color: Theme.dim }
    Say { Layout.fillWidth: true; text: md.p?.trackAlbum || "Unknown album"; pt: 16; weight: Font.Medium; color: Cover.second }
    RowLayout {
      Layout.topMargin: 32; Layout.fillWidth: true; spacing: 8
      Mid { id: now; Layout.alignment: Qt.AlignVCenter; Layout.preferredWidth: Math.max(now.implicitWidth, end.implicitWidth); text: md.clock(md.p?.position); pt: 16; weight: Font.Medium; color: Theme.fg }
      Swell { hue: Cover; id: seek; Layout.fillWidth: true; label: "Seek"; wavy: true; moving: md.playing; live: false; enabled: md.p?.canSeek ?? false; value: (md.p?.position ?? 0) / Math.max(1, md.p?.length ?? 1); onMoved: (v) => md.p.position = v * md.p.length }
      Mid { id: end; Layout.alignment: Qt.AlignVCenter; text: md.clock(md.p?.length); pt: 16; weight: Font.Medium; color: Theme.dim }
    }
    RowLayout {
      Layout.topMargin: 20; Layout.fillWidth: true; spacing: 4
      Pad { hue: Cover; Layout.preferredHeight: 48; implicitWidth: 43; tone: "tonal"; icon: "shuffle"; on: md.p?.shuffle ?? false; enabled: md.p?.shuffleSupported ?? false; onClicked: md.p.shuffle = !md.p.shuffle }
      FramePlay { hue: Cover; Layout.fillWidth: true; size: 32 }
      Pad { hue: Cover; Layout.preferredHeight: 48; implicitWidth: 43; tone: "tonal"; icon: md.p?.loopState === MprisLoopState.Track ? "repeat_one" : "repeat"; on: !!md.p && md.p.loopSupported && md.p.loopState !== MprisLoopState.None; enabled: md.p?.loopSupported ?? false; onClicked: md.p.loopState = md.p.loopState === MprisLoopState.None ? MprisLoopState.Track : md.p.loopState === MprisLoopState.Track ? MprisLoopState.Playlist : MprisLoopState.None }
    }
    RowLayout {
      Layout.topMargin: 12; Layout.fillWidth: true; spacing: 8
      Icon { Layout.alignment: Qt.AlignVCenter; size: 22; color: Theme.dim; name: !md.canVolume || md.appMuted || md.appVolume < 0.005 ? "volume_off" : md.appVolume < 0.5 ? "volume_down" : "volume_up" }
      Swell { hue: Cover; Layout.fillWidth: true; h: 24; label: "Player volume"; enabled: md.canVolume; value: md.appVolume; onMoved: (v) => md.setAppVolume(v) }
      Mid { Layout.preferredWidth: 46; text: Math.round((md.appMuted ? 0 : md.appVolume) * 100) + "%"; pt: 14; weight: Font.Medium; color: Theme.dim }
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
        width: ListView.view.width; text: modelData.s || ". . ."; wrapMode: Text.Wrap; pt: 14; color: here ? Cover.accent : lh.hovered ? Theme.fg : Theme.line
        opacity: Math.max(0, Math.min(1, Math.min(at, verse.height - at) / 24))
        Behavior on color { ColorAnimation { duration: Theme.ms(300) } }
        HoverHandler { id: lh; cursorShape: Qt.PointingHandCursor }
        TapHandler { enabled: md.p?.canSeek ?? false; onTapped: md.p.position = parent.modelData.t }
      }
    }
    Split {
      hue: Cover
      anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
      icon: "animated_images"; text: md.p?.identity ?? "No players"; least: 250; most: 250
      items: Media.players.map((x) => [x === md.p ? "check" : "music_note", x.identity, () => Media.picked = x, x === md.p])
      onClicked: if (md.p?.canRaise) { md.p.raise(); bar.close() }
    }
  }
}
