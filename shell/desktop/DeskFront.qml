import QtQuick
import QtQuick.Effects
import qs.core
import qs.services
import qs.ui
// The people and characters of the wallpaper once more, over the clock. Lies exactly on the wallpaper, and slides with it.
Item {
  id: root
  required property Image picture
  required property string path
  required property bool ready         // the wallpaper is at rest
  required property rect clock         // in here
  readonly property var cut: Depth.cuts[path] ?? null
  // How much of the clock they would hide, from 0 to 1. The picture fills this item, so some of it is cut off.
  readonly property real hidden: {
    const g = cut?.grid
    if (!g || clock.width <= 0 || picture.implicitWidth <= 0) return 1
    const k = Math.max(width / picture.implicitWidth, height / picture.implicitHeight), w = picture.implicitWidth * k, h = picture.implicitHeight * k
    const ox = (width - w) / 2, oy = (height - h) / 2, rows = g.length, cols = g[0].length, at = (v, n) => Math.max(0, Math.min(n - 1, Math.floor(v * n)))
    let sum = 0, n = 0
    for (let y = at((clock.y - oy) / h, rows); y <= at((clock.y + clock.height - oy) / h, rows); y++)
      for (let x = at((clock.x - ox) / w, cols); x <= at((clock.x + clock.width - ox) / w, cols); x++) { sum += +g[y][x]; n++ }
    return n ? sum / n / 9 : 1
  }
  readonly property bool shown: ready && mask.status === Image.Ready && hidden < 0.5
  Image { id: mask; anchors.fill: parent; visible: false; asynchronous: true; cache: false; source: root.cut ? "file://" + root.cut.file : ""; fillMode: Image.PreserveAspectCrop }
  MultiEffect {
    anchors.fill: parent; source: root.picture; autoPaddingEnabled: false
    // Without these two every edge is hard, and a rim of the background comes along.
    maskThresholdMin: 0.5; maskSpreadAtMin: 1
    maskEnabled: true; maskSource: ShaderEffectSource { sourceItem: mask; hideSource: false; visible: false }
    visible: opacity > 0; opacity: root.shown ? 1 : 0
    Behavior on opacity { enabled: root.ready; NumberAnimation { duration: Theme.ms(450); easing.type: Easing.OutCubic } }
  }
}
