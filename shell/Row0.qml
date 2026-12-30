import QtQuick
import QtQuick.Layouts
// Draws one Schema.js row and keeps it in sync with Cfg.
Line {
  id: root
  property var r
  property var from: null
  signal open(string page)
  readonly property var v: r.k ? Cfg.get(r.k) : null
  title: r.n
  hint: from && r.k ? from.n : r.s
  visible: !r.when || !!Cfg.get(r.when)
  Btn {
    h: 32; flat: true; icon: "undo"
    readonly property bool moved: !!root.r.k && JSON.stringify(root.v) !== JSON.stringify(Cfg.initial(root.r.k))
    opacity: moved ? 1 : 0; enabled: moved
    Accessible.name: "Back to default"
    onClicked: Cfg.set(root.r.k, Cfg.initial(root.r.k))
  }
  Loader {
    // Short lists become a button group, longer ones a menu.
    readonly property bool brief: root.r.t === "pick" && typeof root.r.o !== "string" && root.r.o.length <= 4 && root.r.o.map((x) => x[1]).join("").length <= 26
    sourceComponent: ({ "switch": sw, range: rg, pick: brief ? sg : pk, text: tx, color: cl, link: ln })[root.r.t]
    Component { id: sw; Toggle { on: root.v; onToggled: Cfg.set(root.r.k, !root.v) } }
    Component {
      id: rg
      RowLayout {
        spacing: 12
        Slide { implicitWidth: 230; from: root.r.min; to: root.r.max; step: root.r.step; value: root.v; onMoved: (v) => Cfg.set(root.r.k, v) }
        Txt { Layout.preferredWidth: 78; horizontalAlignment: Text.AlignRight; step: -1; weight: Font.Medium; text: (root.r.step < 1 ? root.v.toFixed(root.r.step < 0.1 ? 2 : 1) : root.v) + root.r.u; elide: Text.ElideNone }
      }
    }
    Component { id: sg; Seg { options: root.r.o; value: root.v; onPicked: (v) => Cfg.set(root.r.k, v) } }
    Component { id: pk; Pick { options: typeof root.r.o === "string" ? Sys.options(root.r.o) : root.r.o; fontPreview: root.r.o === "fonts"; value: root.v; onPicked: (v) => Cfg.set(root.r.k, v) } }
    Component { id: tx; Field { text: root.v; hint: "None"; onAccepted: (t) => { if (t !== root.v) Cfg.set(root.r.k, t) } } }
    Component {
      id: cl
      RowLayout {
        spacing: 10
        Repeater {
          model: ["#b3c7ec", "#a8d5a2", "#f0c17a", "#f29b9b", "#d3a9f0", "#7fd4d0"]
          Rectangle { required property string modelData; implicitWidth: 30; implicitHeight: 30; radius: 15; color: modelData; border.width: root.v === modelData ? 3 : 0; border.color: Theme.fg; MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Cfg.set(root.r.k, parent.modelData) } }
        }
        Field { implicitWidth: 116; text: root.v; onAccepted: (t) => { if (/^#[0-9a-f]{6}$/i.test(t)) Cfg.set(root.r.k, t); else text = root.v } }
      }
    }
    Component { id: ln; Btn { icon: "arrow_forward"; onClicked: root.open(root.from.id) } }
  }
}
