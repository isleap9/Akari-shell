import QtQuick
import QtQuick.Layouts
import qs.core
import qs.settings.pieces
// Draws one Schema.js row with the right kind of card, and keeps it in step with the settings.
Loader {
  id: root
  required property var r
  property bool first: false
  property bool last: false
  readonly property string key: r.k
  readonly property var v: Cfg.get(r.k)
  readonly property bool list: typeof r.o === "string"
  function put(v) { Cfg.set(r.k, v) }
  function hint() {
    let h = r.s || ""
    if (r.k === "displays.ddc" && !Sys.hasDdc) h += (h ? "  ·  " : "") + "Get 'Monitor brightness' in Akari Hello"
    if (r.k === "bar.wave" && !Sys.hasCava) h += (h ? "  ·  " : "") + "Get 'Sound' in Akari Hello for the visualiser"
    return h
  }
  Layout.fillWidth: true
  visible: Cfg.meets(r.when)
  sourceComponent: r.t === "range" ? (r.spin || (r.step === 1 && r.max - r.min < 30) ? step : slide) : r.t === "pick" && ["browsers", "files", "editors"].includes(r.o) ? app : ({ "switch": flip, pick: pick, text: text, color: color })[r.t]
  Component { id: flip; SetFlip { first: root.first; last: root.last; key: root.key; title: root.r.n; hint: root.hint(); on: root.v; onToggled: root.put(!root.v) } }
  Component { id: slide; SetSlide { first: root.first; last: root.last; key: root.key; title: root.r.n; hint: root.r.s; value: root.v; from: root.r.min; to: root.r.max; step: root.r.step; shown: (root.r.step < 1 ? root.v.toFixed(root.r.step < 0.1 ? 2 : 1) : root.v) + root.r.u; onMoved: (v) => root.put(v) } }
  Component { id: step; SetStep { first: root.first; last: root.last; key: root.key; title: root.r.n; hint: root.r.s; value: root.v; from: root.r.min; to: root.r.max; step: root.r.step; unit: root.r.u; onMoved: (v) => root.put(v) } }
  Component { id: pick; SetPick { first: root.first; last: root.last; key: root.key; title: root.r.n; hint: root.r.s; value: root.v; options: root.list ? Sys.options(root.r.o) : root.r.o; fontPreview: root.r.o === "fonts"; onPicked: (v) => root.put(v) } }
  Component { id: text; SetText { first: root.first; last: root.last; key: root.key; title: root.r.n; hint: root.r.s; value: root.v; placeholder: root.r.d || "None"; browse: !!root.r.browse; onEdited: (t) => root.put(t) } }
  Component { id: color; SetColor { first: root.first; last: root.last; key: root.key; title: root.r.n; hint: root.r.s; value: root.v; onPicked: (v) => root.put(v) } }
  Component {
    id: app
    SetPop {
      id: pop
      readonly property var options: Sys.options(root.r.o)
      first: root.first; last: root.last; key: root.key; title: root.r.n
      icon: ({ browsers: "public", files: "folder", editors: "edit_note" })[root.r.o]
      hint: options.find((o) => o[0] === root.v)?.[1] ?? (root.v || "Not chosen")
      tall: Math.max(200, Math.min(400, options.length * 56 + (options.length > 7 ? 44 : 0)))
      body: SetApps { options: pop.options; value: root.v; onPicked: (v) => { root.put(v); pop.close() } }
    }
  }
}
