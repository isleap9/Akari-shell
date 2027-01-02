import QtQuick
import qs.core
import qs.services
// Rain or snow in front of the wallpaper (`wall.sky`). It draws the screen again and again, so it runs only while `calm`:
// nothing covers the wallpaper and no game runs. Otherwise it fades away and stops.
Item {
  id: root
  property bool calm: true
  readonly property string want: Cfg.o.wall.sky
  readonly property int code: Weather.ok ? Weather.now.code : 0
  readonly property string falls: want === "rain" || want === "snow" ? want : want !== "real" ? "" : [71, 73, 75, 77, 85, 86].includes(code) ? "snow" : code >= 51 && code <= 67 || code >= 80 && code <= 82 || code >= 95 ? "rain" : ""
  readonly property real much: want !== "real" ? 0.7 : [51, 53, 56, 61, 66, 71, 77, 80, 85].includes(code) ? 0.4 : [65, 67, 75, 82, 86, 95, 96, 99].includes(code) ? 1 : 0.7
  property string kind                 // stays while it fades away
  onFallsChanged: if (falls) kind = falls
  Component.onCompleted: kind = falls
  readonly property bool on: calm && falls !== "" && Theme.ms(100) > 0
  ShaderEffect {
    id: sky
    anchors.fill: parent
    visible: opacity > 0; opacity: root.on ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 900 } }
    property real time: 0
    property vector4d area: Qt.vector4d(width, height, root.kind === "snow" ? 1 : 0, root.much)
    fragmentShader: "../shaders/sky.frag.qsb"
    Timer {
      property double last: 0
      // Not every frame of a fast screen: snow is slow, and rain looks the same.
      interval: root.kind === "snow" ? 33 : 20; repeat: true; running: sky.visible
      onRunningChanged: last = Date.now()
      onTriggered: { const now = Date.now(); sky.time = (sky.time + Math.min(0.1, (now - last) / 1000)) % 900; last = now }
    }
  }
}
