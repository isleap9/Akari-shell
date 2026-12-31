import QtQuick
import QtQuick.Effects
import qs.core
import qs.services
import qs.ui
// Caelestia's wallpaper visualiser and lyrics together: two mirrored sides across the whole screen under the frame,
// leaving a gap in the middle for the synced lyrics when they are on. Without lyrics the bars take the whole width.
Item {
  id: root
  property real barScale: 2.8
  readonly property bool live: Media.player?.isPlaying ?? false
  readonly property bool lyricsOn: Cfg.o.desk.lyrics !== false
  property bool counted: false
  function sync(on) { if (on !== counted) { Cava.users += on ? 1 : -1; counted = on } }
  onLiveChanged: sync(live)
  Component.onDestruction: { sync(false); if (lyricCounted) Lyrics.wants-- }

  // Lyrics are fetched only while the wallpaper lyrics are shown.
  readonly property bool activeLyrics: visible && lyricsOn
  property bool lyricCounted: false
  function syncLyrics(on) { if (on !== lyricCounted) { lyricCounted = on; Lyrics.wants += on ? 1 : -1 } }
  onActiveLyricsChanged: syncLyrics(activeLyrics)

  Component.onCompleted: { sync(live); syncLyrics(activeLyrics); measureLines() }
  TextMetrics {
    id: measure
    font.family: Theme.font
    font.pixelSize: Math.round(14 * Theme.size / 11.25)
    font.weight: Font.Normal
  }
  property real textWidth: 0
  function measureLines() {
    let best = 0
    for (const l of Lyrics.lines) {
      measure.text = l.s || ""
      if (measure.advanceWidth > best) best = measure.advanceWidth
    }
    root.textWidth = best
  }
  Connections { target: Lyrics; function onLinesChanged() { root.measureLines() } }
  Connections { target: Theme; function onSizeChanged() { root.measureLines() } }

  readonly property real lyricsW: !lyricsOn || width <= 0 ? 0 : Math.max(240, Math.min(560, Math.min(width * 0.5, textWidth + 16)))
  property real gapWidth: lyricsOn ? Math.min(width * 0.7, Math.max(240, lyricsW + 64)) : 0
  property real centerGap: width > 0 ? gapWidth / width : 0
  Behavior on centerGap { NumberAnimation { duration: Theme.ms(350); easing.type: Easing.OutCubic } }
  readonly property int count: Cava.count
  readonly property real sideWidth: width * (1 - centerGap) / 2
  readonly property real slot: sideWidth / count
  readonly property real spacing: 4
  readonly property real barWidth: Math.max(0, slot - spacing)
  readonly property real heightFactor: Math.max(0.08, Math.min(1.25, barScale / 2.8))
  readonly property real maxBar: height * 0.4 * heightFactor
  readonly property real rounding: 12

  Repeater {
    model: root.count * 2
    Rectangle {
      required property int index
      readonly property int side: index < root.count ? 0 : 1
      readonly property int i: index % root.count
      readonly property int valueIndex: side ? i : root.count - i - 1
      readonly property real value: Math.max(0, Math.min(1, Cava.bars[valueIndex] ?? 0))
      readonly property real barHeight: value * root.maxBar
      readonly property real radius: Math.min(root.rounding, root.barWidth / 2, barHeight)
      visible: barHeight > 0
      x: (side ? root.width - root.sideWidth : 0) + i * root.slot
      y: root.height - barHeight
      width: root.barWidth; height: barHeight
      topLeftRadius: radius; topRightRadius: radius; bottomLeftRadius: 0; bottomRightRadius: 0
      gradient: Gradient {
        GradientStop { position: 0; color: Theme.tint(Theme.mix(Theme.accent, Theme.inversePrimary, (root.maxBar - barHeight) / Math.max(1, root.maxBar)), 0.7) }
        GradientStop { position: 1; color: Theme.tint(Theme.inversePrimary, 0.7) }
      }
    }
  }

  // Caelestia's synced lyrics, centred in the gap the visualiser leaves for them.
  Item {
    id: lyricBox
    visible: opacity > 0
    opacity: root.lyricsOn ? 1 : 0
    width: root.lyricsW; height: 220
    anchors.horizontalCenter: parent.horizontalCenter
    anchors.bottom: parent.bottom
    anchors.bottomMargin: 34
    Behavior on opacity { NumberAnimation { duration: Theme.ms(220) } }
    Say { visible: Lyrics.lines.length === 0 && Desk.edit; anchors.centerIn: parent; text: "Lyrics show up here"; pt: 14; color: Theme.line }
    ListView {
      id: verse
      anchors.fill: parent
      clip: true; spacing: 8; model: Lyrics.lines
      function follow() {
        if (moving || Lyrics.at < 0 || Lyrics.lines.length === 0) return
        glide.stop()
        const was = contentY
        positionViewAtIndex(Lyrics.at, ListView.Center)
        glide.to = contentY
        contentY = was
        glide.start()
      }
      onCountChanged: Qt.callLater(follow)
      onWidthChanged: Qt.callLater(follow)
      NumberAnimation { id: glide; target: verse; property: "contentY"; duration: Theme.ms(600); easing.type: Easing.OutCubic }
      Connections { target: Lyrics; function onAtChanged() { verse.follow() } }
      delegate: Say {
        id: line
        required property var modelData
        required property int index
        readonly property bool here: index === Lyrics.at
        readonly property real at: y - verse.contentY + height / 2
        width: ListView.view.width; text: modelData.s || ". . ."; wrapMode: Text.Wrap; pt: 14; horizontalAlignment: Text.AlignHCenter
        color: here ? Theme.accent : lh.hovered ? Theme.fg : Theme.line
        opacity: Math.max(0, Math.min(1, Math.min(at, verse.height - at) / 30))
        layer.enabled: here
        layer.effect: MultiEffect { shadowEnabled: true; shadowColor: Theme.accent; shadowOpacity: 0.5; shadowBlur: 0.6; blur: 0.4 }
        Behavior on color { ColorAnimation { duration: Theme.ms(300) } }
        HoverHandler { id: lh; cursorShape: Qt.PointingHandCursor }
        TapHandler { enabled: Media.player?.canSeek ?? false; onTapped: Media.player.position = line.modelData.t }
      }
    }
  }
  Timer { running: root.live && root.lyricsOn && Lyrics.lines.length > 0; interval: 250; repeat: true; onTriggered: Media.player?.positionChanged() }
}
