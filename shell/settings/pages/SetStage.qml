import QtQuick
import Quickshell.Widgets
import qs.core
import qs.services
import qs.ui
import "../../core/Schema.js" as Schema
// A small screen with your wallpaper and one look of the bar on it, drawn by stage.frag. It has the bar's edge, size and frame
// as they are set, a good deal thicker than to scale, or nobody would see them. Changing `look` morphs it.
ClippingRectangle {
  id: root
  property string look: Cfg.barLook
  property bool big: false             // shows your widgets and two windows as well
  readonly property var to: look !== Cfg.barLook && Schema.PRESETS[look] ? Schema.PRESETS[look][1] : { "bar.style": Cfg.o.bar.style, "bar.shape": Cfg.o.bar.shape, "bar.form": Cfg.o.bar.form, "bar.length": Cfg.o.bar.length, "bar.place": Cfg.o.bar.place }
  readonly property var form: Bars.formOf(to["bar.form"])
  readonly property bool afloat: to["bar.style"] === "island"
  readonly property string shape: { const s = to["bar.shape"] ?? "full"; return afloat && s === "full" ? "notch" : s }
  readonly property string place: look === Cfg.barLook || !to["bar.place"] ? Cfg.o.bar.place : to["bar.place"]
  readonly property string e: Cfg.o.bar.edge
  readonly property bool v: e === "left" || e === "right"
  readonly property bool far: e === "right" || e === "bottom"
  readonly property real len: v ? height : width
  // A drawn bar brings a size and roundness of its own. Yours come back with the other looks.
  function own(k) { const was = look !== Cfg.barLook ? Cfg.o.extra["bar." + k] : undefined; return was ? was[0] : Cfg.o.bar[k] }
  readonly property real t: big ? 12 + own("size") / 6 : 6 + own("size") / 14
  function rim(side) { const c = Cfg.o.bar, n = c.rims ? c["rim" + side] : c.rim; return n ? Math.min(t, (big ? 2 : 1.5) + n / (big ? 4 : 10)) : 0 }
  readonly property var rims: ({ left: rim("Left"), top: rim("Top"), right: rim("Right"), bottom: rim("Bottom") })
  readonly property real gap: 2 + own("gap") / (big ? 2 : 6)
  readonly property real bend: own("radius") / (big ? 2.4 : 6)
  property real lift: afloat ? 1 : 0
  Behavior on lift { Move { base: 480 } }
  // Your widgets, and what an empty middle gets when a look needs one.
  readonly property var names: [Cfg.o.bar.start, !Cfg.o.bar.center.length && look !== Cfg.barLook && Cfg.hollow(look) ? ["island"] : Cfg.o.bar.center, Cfg.o.bar.end]
  readonly property var lens: big ? [r0, r1, r2].map((r) => r.n ? (v ? r.implicitHeight : r.implicitWidth) + 12 : 0) : [names[0].length ? len * 0.2 : 0, names[1].length || !shown ? len * 0.16 : 0, names[2].length ? len * 0.2 : 0]
  readonly property bool shown: look === Cfg.barLook      // the small ones show what a look is meant to be, unless you wear it
  // Where the three groups and the three pieces are along the edge, as `plan` in Bar.qml has it.
  readonly property var plan: {
    const a = lens[0], b = lens[1], c = lens[2], A = afloat ? rims[v ? "top" : "left"] + gap : 0, Z = len - (afloat ? rims[v ? "bottom" : "right"] + gap : 0), mid = Math.max(A + a, (len - b) / 2)
    const far = Z + 40, near = A - 40, s = (x, n) => n ? [x, x + n] : [x, x]
    if (form) return { at: [lane("start"), lane("center"), lane("end")], segs: [[0, 0], [0, 0], [0, 0]] }
    if (shape === "tabs") return { at: [A, mid, Z - c], segs: [afloat ? s(A, a) : [near, A + a], s(mid, b), afloat ? s(Z - c, c) : [Z - c, far]] }
    if (shape === "ends") return { at: [A, A + a, Z - c], segs: [[near, A + a + b], [near, A + a + b], [Z - c, far]] }
    if (shape === "notch") { const n = Math.min(Z - A, Math.max(a + b + c, (Z - A) * (to["bar.length"] ?? 0) / 100)), x = place === "start" ? A : place === "end" ? Z - n : (A + Z - n) / 2; return { at: [x, x + Math.max(a, (n - b) / 2), x + n - c], segs: [[x, x + n], [x, x + n], [x, x + n]] } }
    return { at: [A, mid, Z - c], segs: [[near, far], [near, far], [near, far]] }
  }
  // A form's groups: in the middle of the piece that is theirs.
  readonly property real formLong: (to["bar.length"] / 100 || (afloat ? 0.46 : 1)) * len
  readonly property real formFrom: to["bar.place"] === "start" ? 0 : (len - formLong) / 2
  readonly property var lanes: ({ start: [0, 0.24], center: [0.41, 0.18], end: [0.76, 0.24] })
  function lane(on) { const l = lanes[on], i = ["start", "center", "end"].indexOf(on); return formFrom + (l[0] + l[1] / 2) * formLong - lens[i] / 2 }
  readonly property real lo: rims[e] * lift + gap * lift - 30 * (1 - lift)
  readonly property real hi: t + (rims[e] + gap) * lift
  function slab(s) { return e === "top" ? Qt.vector4d(s.from, lo, s.to, hi) : e === "bottom" ? Qt.vector4d(s.from, height - hi, s.to, height - lo) : e === "left" ? Qt.vector4d(lo, s.from, hi, s.to) : Qt.vector4d(width - hi, s.from, width - lo, s.to) }
  component Seg: Item { property int i; property real from: root.plan.segs[i][0]; property real to: root.plan.segs[i][1]; Behavior on from { Move { base: 480 } } Behavior on to { Move { base: 480 } } }
  Seg { id: s0; i: 0 }
  Seg { id: s1; i: 1 }
  Seg { id: s2; i: 2 }

  color: Theme.low
  Image {
    anchors.fill: parent; asynchronous: true; source: Walls.still ? "file://" + Walls.still : ""; sourceSize.width: 900
    fillMode: Image.PreserveAspectCrop; opacity: status === Image.Ready ? 1 : 0; Behavior on opacity { Ease { slow: true } }
  }
  // Two windows, clear of the bar the way real ones are.
  Item {
    visible: root.big
    readonly property real pad: 6
    readonly property real off: root.hi + pad
    x: (root.e === "left" ? off : root.rims.left + pad); y: (root.e === "top" ? off : root.rims.top + pad)
    width: root.width - x - (root.e === "right" ? off : root.rims.right + pad); height: root.height - y - (root.e === "bottom" ? off : root.rims.bottom + pad)
    Repeater {
      model: 2
      Rectangle {
        required property int index
        x: index ? parent.width * 0.58 + 3 : 0; width: index ? parent.width - x : parent.width * 0.58 - 3; height: parent.height
        radius: Math.min(8, Theme.radius / 2); color: Qt.alpha(Theme.card, 0.82)
        Column { x: 12; y: 12; spacing: 7; Repeater { model: 4; Rectangle { required property int index; width: [70, 110, 90, 50][index]; height: 4; radius: 2; color: Theme.fg; opacity: index ? 0.14 : 0.32 } } }
      }
    }
  }
  ShaderEffect {
    anchors.fill: parent
    property vector4d area: Qt.vector4d(width, height, root.bend, (root.big ? 12 : 5) * (1 - root.lift))
    property vector4d hole: Qt.vector4d(root.rims.left, root.rims.top, width - root.rims.right, height - root.rims.bottom)
    property vector4d a: root.form ? Qt.vector4d(0, 0, 0, 0) : root.slab(s0)
    property vector4d b: root.form ? Qt.vector4d(0, 0, 0, 0) : root.slab(s1)
    property vector4d c: root.form ? Qt.vector4d(0, 0, 0, 0) : root.slab(s2)
    // The large one has the bar's real colour and an outline. In the small ones the bar has to stand out from any wallpaper.
    readonly property color ink: root.big ? Theme.bg : root.shown ? Theme.accent : Theme.mix(Theme.fg, Theme.bg, 0.4)
    property vector4d tone: Qt.vector4d(ink.r, ink.g, ink.b, 1)
    property vector4d line: Qt.vector4d(Theme.fg.r, Theme.fg.g, Theme.fg.b, root.big ? 0.45 : 0)
    property real bend: Math.min(root.bend, root.t / 2)
    fragmentShader: Qt.resolvedUrl("../../shaders/stage.frag.qsb")
  }
  // The pieces of a drawn bar, roughly.
  Repeater {
    model: root.form ? root.form.pieces.filter((p) => !p.cut) : []
    Rectangle {
      id: bit
      required property var modelData
      readonly property var l: root.lanes[modelData.on] ?? [0, 1]
      readonly property var line: root.form?.line
      readonly property real thin: modelData.cross[1] - modelData.cross[0]
      readonly property real thick: Math.max(2, root.t * Math.min(1, thin))
      readonly property real deep: !root.afloat || modelData.edge ? 0 : root.rims[root.e] + root.gap + (root.t - thick) / 2
      readonly property real lean: modelData.slant / 40
      color: Bars.fill(modelData.fill)
      border.width: line && line.color !== "faint" ? 1 : 0; border.color: line ? Bars.paint(line.color) : "transparent"
      radius: modelData.slant ? 1 : modelData.corner === "cut" ? 3 : Math.min(root.bend, thick / 2)
      width: root.v ? thick : root.formLong * l[1]; height: root.v ? root.formLong * l[1] : thick
      x: root.v ? (root.far ? root.width - thick - deep : deep) : root.formFrom + root.formLong * l[0]
      y: root.v ? root.formFrom + root.formLong * l[0] : root.far ? root.height - thick - deep : deep
      transform: Matrix4x4 { matrix: root.v ? Qt.matrix4x4(1, 0, 0, 0, -bit.lean, 1, 0, bit.lean * bit.thick / 2, 0, 0, 1, 0, 0, 0, 0, 1) : Qt.matrix4x4(1, -bit.lean, 0, bit.lean * bit.thick / 2, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
    }
  }
  component Group: Along {
    id: g
    property int i
    readonly property int n: root.big ? root.names[i].length : 0
    readonly property real at: root.plan.at[i] + 6
    readonly property real deep: root.hi - root.t / 2
    readonly property int size: Math.round(root.t * 0.62)
    vertical: root.v; spacing: 4; visible: n > 0
    scale: root.form ? Math.max(0.3, Math.min(1, (root.formLong * root.lanes[["start", "center", "end"][i]][1] - 10) / Math.max(1, root.lens[i] - 12))) : 1
    x: root.v ? (root.far ? root.width - deep : deep) - width / 2 : at
    y: root.v ? at : (root.far ? root.height - deep : deep) - height / 2
    Behavior on x { enabled: !root.v; Move { base: 480 } }
    Behavior on y { enabled: root.v; Move { base: 480 } }
    Repeater {
      model: root.big ? root.names[g.i] : []
      Item {
        id: one
        required property string modelData
        readonly property bool time: !root.v && (modelData === "clock" || modelData === "island")
        readonly property bool dots: modelData === "workspaces"
        implicitWidth: time ? now.implicitWidth : dots && !root.v ? 30 : g.size; implicitHeight: dots && root.v ? 30 : g.size
        Txt { id: now; visible: one.time; anchors.centerIn: parent; text: visible ? Qt.formatTime(new Date(), "HH:mm") : ""; font.pixelSize: Math.round(g.size * 0.85); weight: Font.Medium }
        Repeater { model: one.dots ? 3 : 0; Rectangle { required property int index; readonly property real p: index ? 10 + index * 7 : 0; readonly property real l: index ? 4 : 12; x: root.v ? (one.width - 4) / 2 : p; y: root.v ? p : (one.height - 4) / 2; width: root.v ? 4 : l; height: root.v ? l : 4; radius: 2; color: index ? Theme.dim : Theme.accent } }
        Icon { visible: !one.time && !one.dots; anchors.centerIn: parent; size: g.size; name: Schema.MODULES.find((m) => m[0] === one.modelData)?.[2] ?? "widgets" }
      }
    }
  }
  Group { id: r0; i: 0 }
  Group { id: r1; i: 1 }
  Group { id: r2; i: 2 }
}
