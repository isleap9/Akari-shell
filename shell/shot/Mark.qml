import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import qs.core

// One thing drawn on a screenshot, in the picture's own pixels: { t, c: colour, w: thickness, pts or x0, y0, x1, y1, text }.
Item {
  id: root
  required property var m
  property Item base              // the picture, for what hides a part of it
  readonly property real lx: Math.min(m.x0, m.x1)
  readonly property real ty: Math.min(m.y0, m.y1)
  readonly property real wide: Math.abs(m.x1 - m.x0)
  readonly property real high: Math.abs(m.y1 - m.y0)
  anchors.fill: parent
  Loader { anchors.fill: parent; sourceComponent: ({ pen: line, arrow: line, box: box, text: words, pixel: hide, blur: hide })[root.m.t] ?? null }

  function pen(p) {
    if (p.length < 2) return "M " + p[0].x + " " + p[0].y + " l 0.1 0"
    let s = "M " + p[0].x + " " + p[0].y
    for (let i = 1; i < p.length - 1; i++) s += " Q " + p[i].x + " " + p[i].y + " " + (p[i].x + p[i + 1].x) / 2 + " " + (p[i].y + p[i + 1].y) / 2
    return s + " L " + p[p.length - 1].x + " " + p[p.length - 1].y
  }
  function arrow(m) {
    const a = Math.atan2(m.y1 - m.y0, m.x1 - m.x0), n = Math.min(m.w * 4.5, Math.hypot(m.x1 - m.x0, m.y1 - m.y0) * 0.6)
    const tip = (d) => (m.x1 - n * Math.cos(a + d)) + " " + (m.y1 - n * Math.sin(a + d))
    return "M " + m.x0 + " " + m.y0 + " L " + m.x1 + " " + m.y1 + " M " + tip(0.55) + " L " + m.x1 + " " + m.y1 + " L " + tip(-0.55)
  }
  Component {
    id: line
    Shape {
      preferredRendererType: Shape.CurveRenderer
      ShapePath {
        strokeColor: root.m.c; strokeWidth: root.m.w; fillColor: "transparent"; capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
        PathSvg { path: root.m.t === "pen" ? root.pen(root.m.pts) : root.arrow(root.m) }
      }
    }
  }
  Component { id: box; Item { Rectangle { x: root.lx; y: root.ty; width: root.wide; height: root.high; radius: root.m.w * 1.5; color: "transparent"; border { width: root.m.w; color: root.m.c } } } }
  Component { id: words; Item { Text { x: root.m.x0; y: root.m.y0; text: root.m.text; textFormat: Text.PlainText; color: root.m.c; renderType: Text.CurveRendering; font { family: Theme.font; pixelSize: root.m.w; weight: Font.DemiBold } } } }
  // Hidden for good: what is drawn has only one colour for each block of the picture, and the blur smooths nothing else than that.
  Component {
    id: hide
    Item { Item {      // the Loader gives the outer one its own size
      x: root.lx; y: root.ty; width: root.wide; height: root.high
      ShaderEffectSource {
        id: blocks
        anchors.fill: parent
        sourceItem: root.base; sourceRect: Qt.rect(root.lx, root.ty, Math.max(1, root.wide), Math.max(1, root.high))
        textureSize: Qt.size(Math.max(1, Math.round(root.wide / root.m.w)), Math.max(1, Math.round(root.high / root.m.w)))
        smooth: root.m.t === "blur"
      }
      MultiEffect { anchors.fill: parent; visible: root.m.t === "blur"; source: root.m.t === "blur" ? blocks : null; autoPaddingEnabled: false; blurEnabled: true; blur: 1; blurMax: 32 }
    } }
  }
}
