import QtQuick
import QtQuick.Layouts
import qs.settings.pieces
import "../core/Places.js" as Places
// What search found, page by page.
SetPage {
  id: root
  property string text
  title: "Results"
  readonly property var all: Places.index()
  readonly property var hits: {
    const whole = text.trim().toLowerCase(), words = whole.split(/\s+/).filter((w) => w)
    if (!words.length) return []
    const groups = {}
    for (const x of all) {
      const n = x.n.toLowerCase(), rest = (x.n + " " + x.s + " " + x.more + " " + x.p.n).toLowerCase()
      if (!words.every((w) => rest.includes(w))) continue
      const rank = (n.startsWith(whole) ? -1 : n.startsWith(words[0]) ? 0 : words.every((w) => n.includes(w)) ? 1 : words.some((w) => n.includes(w)) ? 2 : 3) + (x.at ? 0.5 : 0)
      const g = groups[x.p.id] || (groups[x.p.id] = { p: x.p, rank: rank, rows: [] })
      g.rank = Math.min(g.rank, rank); g.rows.push({ x: x, rank: rank })
    }
    return Object.values(groups).sort((a, b) => a.rank - b.rank).map((g) => ({ p: g.p, rows: g.rows.sort((a, b) => a.rank - b.rank).map((r) => r.x) }))
  }
  function enter() { if (hits.length) go(hits[0].rows[0].p.id, hits[0].rows[0].at) }
  function focusFirst() { const i = groups.itemAt(0)?.first(); if (i) i.forceActiveFocus() }
  SetEmpty { visible: !root.hits.length; first: true; last: true; icon: "search_off"; text: "No settings match" }
  Repeater {
    id: groups
    model: root.hits
    ColumnLayout {
      id: grp
      required property var modelData
      required property int index
      function first() { return rows.itemAt(0) }
      Layout.fillWidth: true; spacing: 2
      SetHead { first: grp.index === 0; text: Places.trail(grp.modelData.p.id) }
      Repeater {
        id: rows
        model: grp.modelData.rows
        SetLink { required property var modelData; required property int index; first: index === 0; last: index === grp.modelData.rows.length - 1; icon: grp.modelData.p.icon; fill: !grp.modelData.p.noFill; title: modelData.n; hint: modelData.s; onClicked: root.go(modelData.p.id, modelData.at) }
      }
    }
  }
}
