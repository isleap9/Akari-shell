import QtQuick
// Caelestia's wallpaper visualiser: two mirrored sides across the whole screen, under the frame.
// Each side is the same bars in reverse, so the loudest part meets in the middle, with a gap between.
Item {
  id: root
  property real barScale: 2.8
  readonly property bool live: Media.player?.isPlaying ?? false
  property bool counted: false
  function sync(on) { if (on !== counted) { Cava.users += on ? 1 : -1; counted = on } }
  onLiveChanged: sync(live)
  Component.onCompleted: sync(live)
  Component.onDestruction: sync(false)
  readonly property int count: Cava.count
  readonly property real centerGap: 0.2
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
}
