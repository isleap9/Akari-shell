import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
// More clock styles: outlined, very thin, in words, and filling up through the hour.
// The login screen has a link to this file (sddm/ClockMore.qml), so it can only use Qt and what it is given.
Item {
  id: root
  property string kind
  property var parts: ["", ""]       // hours and minutes, as text
  property date date
  property real s: 1
  property color one
  property color two
  property string family
  property bool axis: false          // the font has an axis for its weight, as in Txt.qml
  readonly property string time: parts.join(":")
  readonly property var kinds: ({ outline: outlined, thin: thin, words: words, fill: fill })
  implicitWidth: ld.item?.implicitWidth ?? 0
  implicitHeight: ld.item?.implicitHeight ?? 0
  Loader { id: ld; sourceComponent: root.kinds[root.kind] ?? null }

  component Big: Text {
    property int weight: Font.Bold
    font.family: root.family; font.pixelSize: 190 * root.s; font.features: ({ tnum: 1 })
    font.weight: root.axis ? Font.Normal : weight; font.variableAxes: root.axis ? ({ wght: Math.min(700, weight) }) : ({})
    renderType: Text.QtRendering; textFormat: Text.PlainText
  }

  // The font's own outlines. A letter can be made of parts that overlap, so what lies inside is taken out again.
  Component {
    id: outlined
    Item {
      id: ol
      readonly property real edge: Math.max(1.5, 4 * root.s)
      implicitWidth: ghost.implicitWidth + edge * 2; implicitHeight: 170 * root.s
      Big { id: ghost; visible: false; text: root.time; font.letterSpacing: 8 * root.s }
      TextMetrics { id: high; font: ghost.font; text: root.time }
      component Glyphs: Shape {
        id: gl
        property real line: 0
        anchors.fill: parent; visible: false; layer.enabled: true; layer.samples: 4; layer.smooth: true
        ShapePath {
          strokeWidth: gl.line || -1; strokeColor: root.one; fillColor: root.one; joinStyle: ShapePath.RoundJoin; fillRule: ShapePath.WindingFill
          PathText { x: ol.edge; y: (ol.implicitHeight - high.tightBoundingRect.height) / 2; font: ghost.font; text: root.time }
        }
      }
      Glyphs { id: fat; line: ol.edge * 2 }
      Glyphs { id: inner }
      MultiEffect { anchors.fill: parent; source: fat; maskEnabled: true; maskSource: inner; maskInverted: true; maskThresholdMin: 0.5; maskSpreadAtMin: 1; autoPaddingEnabled: false }
    }
  }

  // Drawn as lines, because the font has nothing this light.
  Component {
    id: thin
    Row {
      spacing: 26 * root.s
      readonly property var lines: ["M32 0C52 0 62 20 62 50C62 80 52 100 32 100C12 100 2 80 2 50C2 20 12 0 32 0", "M16 19L38 0V100", "M4 28C4 10 16 0 32 0C48 0 59 11 59 27C59 42 50 52 38 64L3 100H61",
        "M6 0H56L30 38C48 37 61 49 61 68C61 87 48 100 31 100C16 100 5 92 2 78", "M46 100V0L2 72H62", "M55 0H14L9 44C15 38 23 35 32 35C49 35 61 48 61 67C61 87 48 100 31 100C16 100 6 92 3 79",
        "M46 0L12 47C5 57 2 62 2 69C2 87 15 100 32 100C49 100 62 87 62 69C62 51 49 38 32 38C22 38 14 42 9 51", "M3 0H61L22 100",
        "M32 47C45 47 55 37 55 24C55 10 45 0 32 0C19 0 9 10 9 24C9 37 19 47 32 47C49 47 62 58 62 73C62 89 49 100 32 100C15 100 2 89 2 73C2 58 15 47 32 47",
        "M18 100L52 53C59 43 62 38 62 31C62 13 49 0 32 0C15 0 2 13 2 31C2 49 15 62 32 62C42 62 50 58 55 49"]
      id: tr
      Repeater {
        model: root.time.split("")
        Item {
          id: cell
          required property string modelData
          readonly property bool dots: modelData === ":"
          readonly property real k: 1.5 * root.s
          width: (dots ? 6 : 64) * k; height: 100 * k + 6 * root.s
          Repeater { model: cell.dots ? [0.32, 0.74] : []; Rectangle { required property real modelData; width: 7 * root.s; height: width; radius: width / 2; x: (cell.width - width) / 2; y: cell.height * modelData - width / 2; color: root.two } }
          Shape {
            visible: !cell.dots; x: 0; y: 3 * root.s; preferredRendererType: Shape.CurveRenderer
            ShapePath { strokeWidth: 3.2 * root.s; strokeColor: root.one; fillColor: "transparent"; capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin; scale: Qt.size(cell.k, cell.k); PathSvg { path: tr.lines[+cell.modelData] ?? "" } }
          }
        }
      }
    }
  }

  // To the nearest five minutes, the way people say it.
  Component {
    id: words
    Column {
      spacing: -22 * root.s
      readonly property var say: {
        const hours = ["twelve", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven"], near = Math.round(root.date.getMinutes() / 5) * 5
        const hour = hours[(root.date.getHours() + (near > 30 ? 1 : 0)) % 12], far = near > 30 ? 60 - near : near
        return far ? [({ 5: "five", 10: "ten", 15: "quarter", 20: "twenty", 25: "twenty-five", 30: "half" })[far], (near > 30 ? "to " : "past ") + hour] : [hour, "o’clock"]
      }
      Big { text: parent.say[0]; color: root.one; font.pixelSize: 104 * root.s }
      Big { text: parent.say[1]; color: root.two; font.pixelSize: 104 * root.s }
    }
  }

  // Empty on the hour, full at the next. The level counts from the bottom of the digits to their top.
  Component {
    id: fill
    Item {
      implicitWidth: back.implicitWidth; implicitHeight: 170 * root.s
      TextMetrics { id: tall; font: back.font; text: "0" }
      FontMetrics { id: fm; font: back.font }
      Big { id: back; anchors.verticalCenter: parent.verticalCenter; text: root.time; color: root.one; opacity: 0.3 }
      Item {
        readonly property real foot: back.y + fm.ascent + tall.tightBoundingRect.y + tall.tightBoundingRect.height
        readonly property real level: tall.tightBoundingRect.height * root.date.getMinutes() / 60
        width: parent.width; clip: true; y: foot - level; height: level
        Behavior on height { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
        Behavior on y { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
        Big { y: back.y - parent.y; text: root.time; color: root.one }
      }
    }
  }
}
