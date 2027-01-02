import QtQuick
import QtQuick.Layouts
import qs.core
import qs.settings.pieces
import "../core/Places.js" as Places
// One block of a page (see Places.js): a heading, then a custom block, rows from Schema.js, links to sub-pages, or links to a setting elsewhere.
ColumnLayout {
  id: root
  property var b
  property bool first: false           // on the page
  property bool glued: false           // the next block continues this one
  readonly property string key: b.hero ?? ""
  readonly property string title: Places.head(b)
  readonly property var rows: Places.rows(b)
  readonly property var shown: rows.filter((r) => Cfg.meets(r.when)).map((r) => r.k)
  signal go(string id, string at)
  Layout.fillWidth: true; Layout.topMargin: first || title || b.join ? 0 : 14
  spacing: 2
  SetHead { visible: text && (!root.b.from && !root.b.pick || root.shown.length > 0); text: root.title; first: root.first }
  Loader {
    active: !!root.b.hero; visible: active; Layout.fillWidth: true
    sourceComponent: active ? parts.of[root.b.hero] : null
    SetParts { id: parts; glued: root.glued; onGo: (id) => root.go(id, "") }
  }
  Repeater { model: root.rows; SetAuto { required property var modelData; r: modelData; first: !root.b.join && root.shown[0] === key; last: root.shown[root.shown.length - 1] === key } }
  Repeater {
    model: root.b.also ?? []
    SetLink { required property var modelData; required property int index; first: index === 0; last: index === root.b.also.length - 1; icon: "arrow_outward"; title: modelData[2]; hint: modelData[3]; onClicked: root.go(modelData[0], modelData[1]) }
  }
  Repeater {
    model: root.b.links ?? []
    SetLink { required property string modelData; required property int index; readonly property var p: Places.page(modelData); first: index === 0; last: index === root.b.links.length - 1; icon: p.icon; title: p.n; hint: parts.status[modelData] ?? p.s; onClicked: root.go(modelData, "") }
  }
}
