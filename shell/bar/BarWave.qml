import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.services
// The music visualiser on the bar. It has a window of its own, only as big as it needs: the bar's covers the whole screen, and
// moving something in there would redraw all of it for every beat. It is there only while something plays.
PanelWindow {
  id: root
  required property var bar
  readonly property var c: bar.c
  readonly property bool upright: bar.vertical
  readonly property bool outside: c.waveAt === "outside"
  readonly property real reach: outside ? Math.round(bar.t * 0.8) : 0      // how far it comes out of the bar
  readonly property real deep: bar.m + bar.t + reach
  readonly property real body: parts.reduce((n, s) => s.cut || s.hi - s.lo < bar.t * 0.4 ? n : n + s.z - s.a, 0)      // too thin for it, like a wire
  readonly property real slot: Math.max(c.waveWidth * 1.7, body / 150)      // never more than about 150 columns
  readonly property real wide: slot / 1.7
  readonly property int count: places.length
  // The low notes are in the middle and go out to both sides.
  function level(i) {
    const at = Math.abs(i + 0.5 - count / 2) / (count / 2) * (Cava.count - 1), k = Math.floor(at), a = Cava.bars[k] ?? 0, b = Cava.bars[k + 1] ?? a
    return Math.max(0, Math.min(1, a + (b - a) * (at - k)))
  }

  // The bar's body as stretches along the edge: from, to, and how deep it lies there. A form has one for each piece.
  readonly property var parts: {
    if (bar.cut) return bar.segsTo.map((s) => ({ a: s[0], z: s[1], lo: 0, hi: bar.t, open: true, r: bar.c.radius, k: 0, lean: 0, cut: false }))
    if (!bar.form) { const p = bar.pod ? [bar.isleTo[0], bar.isleTo[0] + bar.isleTo[1]] : [bar.rimAt(bar.vertical ? "top" : "left"), bar.len - bar.rimAt(bar.vertical ? "bottom" : "right")]; return [{ a: p[0], z: p[1], lo: bar.m, hi: bar.m + bar.t, r: bar.r, k: 0, lean: 0, cut: false }] }
    return bar.bits.filter((b) => b).map((b) => {
      const r = b.r, w = bar.width, h = bar.height, e = bar.edge, p = e === "top" ? [r.x, r.z, r.y, r.w] : e === "bottom" ? [r.x, r.z, h - r.w, h - r.y] : e === "left" ? [r.y, r.w, r.x, r.z] : [r.y, r.w, w - r.z, w - r.x]
      return { a: p[0], z: p[1], lo: Math.max(0, p[2]), hi: p[3], open: p[2] < 0, r: b.s.x, k: b.s.y, lean: Math.abs(b.s.w), cut: b.s.z > 0 }
    })
  }
  // The columns: [from, to in depth, middle along the edge]. None where there is no bar, or a widget to keep clear of.
  readonly property var places: { const out = [], n = Math.floor(bar.len / slot); for (let i = 0; i < n; i++) { const p = (i + 0.5) * slot + (bar.len - n * slot) / 2, at = place(p); if (at) out.push([at[0], at[1], p]) } return out }
  function place(p) {
    if (c.waveClear && bar.rowAt(p, wide / 2 + 12)) return null
    let best = null
    for (const s of parts) {
      const near = Math.min(p - s.a, s.z - p) - wide / 2 - s.lean, r = Math.min(s.r, (s.hi - s.lo) / 2, (s.z - s.a) / 2)
      if (s.cut || near < 1 || s.hi - s.lo < bar.t * 0.4) continue
      const lift = near >= r ? 0 : s.k === 1 ? r - near : s.k === 2 ? Math.sqrt(r * r - near * near) : r - Math.sqrt(r * r - (r - near) * (r - near))
      const lo = s.lo + (s.open ? 0 : lift), hi = s.hi - lift
      if (!best || hi - lo > best[1] - best[0]) best = [lo, hi]
    }
    if (best) for (const s of parts) if (s.cut && p > s.a - wide && p < s.z + wide) { if (s.lo > best[0]) best[1] = Math.min(best[1], s.lo); else best[0] = Math.max(best[0], s.hi) }
    return best && best[1] - best[0] > 6 ? best : null
  }

  WlrLayershell.namespace: "bar-wave-akari"      // not akari-…, or Hyprland blurs the widgets behind it (Sys.qml)
  WlrLayershell.layer: WlrLayer.Top
  exclusionMode: ExclusionMode.Ignore
  anchors { top: bar.edge !== "bottom"; bottom: bar.edge !== "top"; left: bar.edge !== "right"; right: bar.edge !== "left" }
  implicitWidth: deep; implicitHeight: deep
  color: "transparent"
  mask: Region {}
  Component.onCompleted: Cava.users++
  Component.onDestruction: Cava.users--

  Item {
    id: field
    anchors.fill: parent
    opacity: root.c.waveForce / 100
    readonly property color ink: ({ second: Theme.second, third: Theme.third, fg: Theme.fg })[root.c.waveColor] ?? Cover.accent
    Repeater {
      model: root.count
      Rectangle {
        id: col
        required property int index
        readonly property var at: root.places[index] ?? null
        readonly property real v: at ? root.level(index) : 0
        readonly property real most: !at ? 0 : root.outside ? root.reach - 2 : at[1] - at[0] - 4
        readonly property real size: root.c.waveStyle === "dots" ? Math.min(root.wide, most) : v * most
        // It stands on the lower side of a bar on top or at the bottom, on the screen's side of an upright one, and outside on the bar itself.
        readonly property bool down: root.outside || root.bar.edge !== "top"      // counts depth up from its foot
        readonly property real foot: !at ? 0 : root.outside ? at[1] : down ? at[0] + 2 : at[1] - 2
        readonly property real rise: root.c.waveStyle === "mirror" && !root.outside ? (most - size) / 2 : root.c.waveStyle === "dots" ? v * (most - size) : 0
        readonly property real depth: down ? foot + rise : foot - rise - size      // of its near side
        readonly property real along: (at ? at[2] : 0) - root.wide / 2
        readonly property real cross: root.bar.far ? (root.upright ? field.width : field.height) - depth - size : depth
        visible: !!at && v > 0.02
        x: root.upright ? cross : along; y: root.upright ? along : cross
        width: root.upright ? size : root.wide; height: root.upright ? root.wide : size
        radius: Math.min(width, height) / 2; color: field.ink
      }
    }
  }
}
