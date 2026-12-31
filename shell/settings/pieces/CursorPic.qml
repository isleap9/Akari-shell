import QtQuick
import Quickshell.Io
import qs.core
import qs.ui
import "Xcursor.js" as Xcursor
// One cursor theme's normal arrow, read from its Xcursor file and drawn at the size the pointer is set to.
Item {
  id: root
  property string path
  property int size: 24
  property color color: Theme.fg
  property var bytes: null
  property var pic: null
  implicitWidth: size; implicitHeight: size; width: size; height: size
  onSizeChanged: render()
  onPathChanged: { bytes = null; pic = null }
  onPicChanged: paint.requestPaint()
  function render() { pic = bytes ? Xcursor.picture(bytes, size) : null }

  FileView {
    path: root.path
    printErrors: false
    onLoaded: { root.bytes = data(); root.render() }
    onLoadFailed: { root.bytes = null; root.pic = null }
  }
  Icon { visible: !root.pic; anchors.centerIn: parent; name: "arrow_selector_tool"; on: true; size: root.size; color: root.color }
  Canvas {
    id: paint
    anchors.centerIn: parent
    visible: !!root.pic
    width: root.pic ? root.pic.w : 0; height: root.pic ? root.pic.h : 0
    onVisibleChanged: if (visible) requestPaint()
    onPaint: {
      if (!root.pic) return
      // Pixel by pixel, because putImageData() draws nothing here.
      const ctx = getContext("2d"), w = root.pic.w, h = root.pic.h, p = root.pic.data
      ctx.clearRect(0, 0, w, h)
      for (let y = 0, i = 0; y < h; y++) for (let x = 0; x < w; x++, i += 4) {
        if (!p[i + 3]) continue
        ctx.fillStyle = Qt.rgba(p[i] / 255, p[i + 1] / 255, p[i + 2] / 255, p[i + 3] / 255)
        ctx.fillRect(x, y, 1, 1)
      }
    }
  }
}
