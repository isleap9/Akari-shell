import QtQuick
import QtQuick.Layouts
import qs.core
import qs.settings.pieces
import qs.ui
import "../../core/Schema.js" as Schema
// A miniature of one look of the bar, on the edge the bar is on.
Rectangle {
  id: sh
  required property var modelData
  readonly property string kind: modelData[0]
  readonly property bool here: Cfg.barLook === kind
  readonly property var to: Schema.PRESETS[kind][1]
  readonly property bool afloat: to["bar.style"] === "island"
  readonly property bool full: !afloat && (to["bar.shape"] ?? "full") === "full"
  readonly property var form: Bars.formOf(to["bar.form"])
  // Roughly the bar's pieces: where they begin and how long they are along the edge, from 0 to 1.
  readonly property var bits: {
    if (!form && afloat && to["bar.shape"] === "tabs") return [[0.03, 0.22], [0.41, 0.18], [0.75, 0.22]].map((s) => ({ at: s[0], long: s[1], p: null }))
    const some = { tabs: [[0, 0.24], [0.41, 0.18], [0.76, 0.24]], ends: [[0, 0.38], [0.76, 0.24]], notch: [[0.27, 0.46]] }[to["bar.shape"]]
    if (some) return some.map((s) => ({ at: s[0], long: s[1], p: null }))
    if (!form) return [{ at: afloat ? 0.27 : 0, long: afloat ? 0.46 : 1, p: null }]
    const n = to["bar.length"] / 100 || (afloat ? 0.46 : 1), from = to["bar.place"] === "start" ? 0 : (1 - n) / 2
    const lane = { start: [0, 0.24], center: [0.41, 0.18], end: [0.76, 0.24] }
    return form.pieces.filter((p) => !p.cut).map((p) => { const l = lane[p.on] ?? [0, 1]; return { at: from + l[0] * n, long: l[1] * n, p: p } })
  }
  readonly property string e: Cfg.o.bar.edge
  readonly property bool v: e === "left" || e === "right"
  readonly property color ink: here ? Theme.accent : Theme.line
  function pick() { Cfg.wear(kind) }
  Layout.fillWidth: true; implicitHeight: 88; radius: sm.pressed ? 12 : here ? Theme.radius : Math.min(20, Theme.radius)
  color: here ? Theme.secondC : Theme.card
  Behavior on radius { Ease {} }
  Behavior on color { ColorAnimation { duration: Theme.ms(300) } }
  activeFocusOnTab: true
  Accessible.role: Accessible.RadioButton; Accessible.name: modelData[1] + " bar"; Accessible.checked: here; Accessible.onPressAction: pick()
  Keys.onReturnPressed: pick()
  Keys.onSpacePressed: pick()
  SetWave { area: sm }
  SetFocus {}
  Rectangle {
    id: mini
    x: 12; y: 10; width: parent.width - 24; height: 44; radius: 8; color: Theme.bg; clip: true
    Repeater {
      model: sh.full && !sh.form ? 2 : 0
      Corner { required property int index; size: 12; color: sh.ink; turn: ({ top: [0, 1], bottom: [3, 2], left: [0, 3], right: [1, 2] })[sh.e][index]
        x: sh.v ? (sh.e === "left" ? 11 : mini.width - 23) : index ? mini.width - 12 : 0; y: sh.v ? (index ? mini.height - 12 : 0) : sh.e === "top" ? 11 : mini.height - 23 }
    }
    Rectangle { anchors.fill: parent; radius: 8; color: "transparent"; border.width: sh.afloat ? 3 : 5; border.color: sh.ink }
    Repeater {
      model: sh.bits
      Rectangle {
        id: bit
        required property var modelData
        readonly property var p: modelData.p
        readonly property var line: sh.form?.line
        readonly property bool thin: !!p && p.cross[1] - p.cross[0] < 0.5
        readonly property int t: thin ? 3 : 11
        readonly property int g: !sh.afloat || p?.edge ? 0 : thin ? 10 : 6
        readonly property real lean: (p?.slant ?? 0) / 40
        color: p && ["primaryC", "secondC", "thirdC"].includes(p.fill) ? Theme[p.fill] : sh.ink
        border.width: line && line.color !== "faint" ? 1 : 0; border.color: line ? Bars.paint(line.color) : "transparent"
        radius: sh.full && !p ? 0 : p?.slant ? 1 : p?.corner === "cut" ? 3 : 5
        width: sh.v ? t : mini.width * modelData.long; height: sh.v ? mini.height * modelData.long : t
        x: sh.v ? (sh.e === "left" ? g : mini.width - t - g) : mini.width * modelData.at
        y: sh.v ? mini.height * modelData.at : sh.e === "top" ? g : mini.height - t - g
        transform: Matrix4x4 { matrix: sh.v ? Qt.matrix4x4(1, 0, 0, 0, -bit.lean, 1, 0, bit.lean * bit.t / 2, 0, 0, 1, 0, 0, 0, 0, 1) : Qt.matrix4x4(1, -bit.lean, 0, bit.lean * bit.t / 2, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
      }
    }
  }
  Say { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 9 } text: sh.modelData[1]; weight: Font.Medium; color: sh.here ? Theme.secondInk : Theme.fg }
  MouseArea { id: sm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: sh.pick() }
}
