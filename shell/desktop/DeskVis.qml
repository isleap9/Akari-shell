import QtQuick
import QtQuick.Effects
import qs.core
import qs.services
import qs.ui
// Caelestia's wallpaper visualiser: two mirrored sides across the whole screen under the frame, leaving a gap in the middle
// for the small synced lyrics when they are on. Without those the bars take the whole width. DeskLyrics.qml draws the lyrics.
Item {
  id: root
  property real barScale: 2.8
  readonly property bool live: Media.player?.isPlaying ?? false
  readonly property bool lyricsOn: Cfg.o.desk.lyrics !== false
  readonly property bool large: lyricsOn && Cfg.o.desk.lyricsStyle === "large"
  readonly property bool gap: lyricsOn && !large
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

  readonly property real lyricsW: !gap || width <= 0 ? 0 : Math.max(240, Math.min(560, Math.min(width * 0.5, textWidth + 16)))
  property real gapWidth: gap ? Math.min(width * 0.7, Math.max(240, lyricsW + 64)) : 0
  property real centerGap: width > 0 ? gapWidth / width : 0
  Behavior on centerGap { NumberAnimation { duration: Theme.ms(350); easing.type: Easing.OutCubic } }
  readonly property int count: Cava.count
  readonly property real sideWidth: width * (1 - centerGap) / 2
  readonly property real slot: sideWidth / count
  readonly property real spacing: 4
  readonly property real barWidth: Math.max(0, slot - spacing)
  readonly property real heightFactor: Math.max(0.08, Math.min(1.25, barScale / 2.8))
  readonly property real maxBar: height * (large ? 0.2 : 0.4) * heightFactor      // large lyrics get the room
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

  Timer { running: root.live && root.lyricsOn && Lyrics.lines.length > 0; interval: 250; repeat: true; onTriggered: Media.player?.positionChanged() }
}
