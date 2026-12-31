import QtQuick
import QtQuick.Layouts
import qs.core
import qs.settings.pieces
import qs.ui
// Settings > Displays: where the screens stand, and the settings of the chosen one.
// Changes are tried for 15 seconds, then undone unless you keep them.
ColumnLayout {
  id: dp
  spacing: 2
  property var draft: ({})
  property string sel: ""
  property var before: null
  property int secs: 0
  property bool touched: false         // keeps your changes when Hyprland reports in
  readonly property var mons: Sys.monitors
  readonly property var m: mons.find((x) => x.name === sel) ?? null
  readonly property var d: draft[sel] ?? null
  readonly property bool dirty: JSON.stringify(draft) !== JSON.stringify(live())
  Component.onCompleted: { Sys.refreshMonitors(); sync() }
  onMonsChanged: if (!secs && !touched) sync()
  function live() {
    const out = {}
    for (const x of mons) out[x.name] = { mode: x.width + "x" + x.height + "@" + x.refreshRate.toFixed(2), scale: x.scale || 1, transform: x.transform, x: x.x, y: x.y, off: !!x.disabled }
    return out
  }
  function sync() { touched = false; draft = live(); if (!m && mons.length) sel = (mons.find((x) => x.focused) ?? mons[0]).name }
  function edit(k, v) { const n = Object.assign({}, draft); n[sel] = Object.assign({}, n[sel]); n[sel][k] = v; draft = n; touched = true }
  function sizeOf(e) { const p = (e?.mode ?? "1920x1080@60").split(/[x@]/).map(Number), t = (e?.transform ?? 0) % 2; return { w: (t ? p[1] : p[0]) / (e?.scale || 1), h: (t ? p[0] : p[1]) / (e?.scale || 1) } }
  function apply() { touched = false; before = Cfg.o.displays.each; const was = Object.keys(before).length ? before : live(); before = was; Cfg.set("displays.each", draft); secs = 15 }
  function keep() { secs = 0; before = null }
  function revert() { secs = 0; Cfg.set("displays.each", before); before = null }
  Component.onDestruction: if (secs) Cfg.set("displays.each", before)
  Timer { running: dp.secs > 0; interval: 1000; repeat: true; onTriggered: if (dp.secs === 1) dp.revert(); else dp.secs-- }
  function modes(size) { return (m?.availableModes ?? []).filter((x) => x.startsWith(size + "@")).map((x) => parseFloat(x.split("@")[1])).sort((a, b) => b - a) }

  SetBox {
    id: map
    first: true; last: !bar.visible; implicitHeight: 260; label: "Your screens"
    readonly property var on: Object.keys(dp.draft).filter((n) => !dp.draft[n].off)
    readonly property var box: {
      let a = 1e9, b = 1e9, c = -1e9, d = -1e9
      for (const n of on) { const e = dp.draft[n], s = dp.sizeOf(e); a = Math.min(a, e.x); b = Math.min(b, e.y); c = Math.max(c, e.x + s.w); d = Math.max(d, e.y + s.h) }
      return on.length ? { x: a, y: b, w: c - a, h: d - b } : { x: 0, y: 0, w: 1920, h: 1080 }
    }
    readonly property real k: Math.min((width - 96) / box.w, (height - 90) / box.h)
    readonly property real ox: (width - box.w * k) / 2 - box.x * k
    readonly property real oy: (height - (on.length > 1 ? 24 : 0) - box.h * k) / 2 - box.y * k
    Say { visible: !dp.mons.length; anchors.centerIn: parent; width: parent.width - 40; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; text: "Your screens appear here once Hyprland is running"; color: Theme.line }
    Repeater {
      model: map.on
      Rectangle {
        id: scr
        required property string modelData
        readonly property var e: dp.draft[modelData]
        readonly property var s: dp.sizeOf(e)
        readonly property bool here: dp.sel === modelData
        width: s.w * map.k - 4; height: s.h * map.k - 4; radius: here ? 16 : 8
        Behavior on radius { Ease {} }
        Binding on x { when: !dg.drag.active; value: map.ox + scr.e.x * map.k + 2 }
        Binding on y { when: !dg.drag.active; value: map.oy + scr.e.y * map.k + 2 }
        z: dg.drag.active ? 2 : 0
        color: here ? Theme.accent : Theme.secondC
        Behavior on color { ColorAnimation { duration: Theme.ms(300) } }
        activeFocusOnTab: true
        Accessible.role: Accessible.RadioButton; Accessible.name: modelData + ", " + e.mode; Accessible.checked: here
        Keys.onReturnPressed: dp.sel = modelData
        Keys.onSpacePressed: dp.sel = modelData
        // Arrow keys try the other sides of the neighbouring screen.
        Keys.onPressed: (ev) => {
          const by = ({ [Qt.Key_Left]: [-1, 0], [Qt.Key_Right]: [1, 0], [Qt.Key_Up]: [0, -1], [Qt.Key_Down]: [0, 1] })[ev.key]
          if (!by || map.on.length < 2) return
          ev.accepted = true; dp.sel = modelData
          const o = dp.draft[map.on.find((n) => n !== modelData)], z = dp.sizeOf(o)
          drop(by[0] < 0 ? o.x - s.w : by[0] > 0 ? o.x + z.w : e.x, by[1] < 0 ? o.y - s.h : by[1] > 0 ? o.y + z.h : by[0] ? o.y : e.y)
        }
        SetFocus { out: 3 }
        Column {
          anchors.centerIn: parent
          Say { anchors.horizontalCenter: parent.horizontalCenter; text: scr.modelData; pt: 14; weight: Font.Medium; color: scr.here ? Theme.ink : Theme.secondInk }
          Say { anchors.horizontalCenter: parent.horizontalCenter; text: scr.e.mode.split("@")[0].replace("x", " × "); pt: 11; color: scr.here ? Theme.ink : Theme.secondInk }
        }
        MouseArea {
          id: dg
          anchors.fill: parent; drag.target: scr; cursorShape: Qt.SizeAllCursor; preventStealing: true
          onPressed: dp.sel = scr.modelData
          onReleased: if (drag.active) scr.drop((scr.x - 2 - map.ox) / map.k, (scr.y - 2 - map.oy) / map.k)
        }
        // Snap to the closest side of the closest other screen, so there are never gaps or overlaps.
        function drop(px, py) {
          const w = s.w, h = s.h
          let best = null, d0 = 1e12
          for (const n of map.on) {
            if (n === modelData) continue
            const o = dp.draft[n], z = dp.sizeOf(o)
            const cx = Math.max(o.x - w + 80, Math.min(px, o.x + z.w - 80)), cy = Math.max(o.y - h + 80, Math.min(py, o.y + z.h - 80))
            const near = (v, list) => { for (const l of list) if (Math.abs(v - l) < 90) return l; return v }
            const ax = near(cx, [o.x, o.x + z.w - w, o.x + (z.w - w) / 2]), ay = near(cy, [o.y, o.y + z.h - h, o.y + (z.h - h) / 2])
            for (const c of [[o.x - w, ay], [o.x + z.w, ay], [ax, o.y - h], [ax, o.y + z.h]]) {
              const dist = Math.hypot(c[0] - px, c[1] - py)
              const hit = map.on.some((q) => { if (q === modelData) return false; const e = dp.draft[q], f = dp.sizeOf(e); return c[0] < e.x + f.w - 1 && c[0] + w > e.x + 1 && c[1] < e.y + f.h - 1 && c[1] + h > e.y + 1 })
              if (!hit && dist < d0) { d0 = dist; best = c }
            }
          }
          if (best) {
            const n = Object.assign({}, dp.draft)
            n[modelData] = Object.assign({}, n[modelData], { x: Math.round(best[0]), y: Math.round(best[1]) })
            const mx = Math.min(...map.on.map((q) => n[q].x)), my = Math.min(...map.on.map((q) => n[q].y))
            for (const q of map.on) n[q] = Object.assign({}, n[q], { x: n[q].x - mx, y: n[q].y - my })
            dp.draft = n; dp.touched = true
          } else dp.draft = Object.assign({}, dp.draft)
        }
      }
    }
    Say { visible: map.on.length > 1; anchors { bottom: parent.bottom; bottomMargin: 14; horizontalCenter: parent.horizontalCenter } text: "Drag the screens to match your desk"; pt: 11; color: Theme.line }
  }
  SetRow {
    id: bar
    visible: dp.dirty || dp.secs > 0; last: true; icon: dp.secs ? "timer" : "pending"; tint: Theme.accent
    title: dp.secs ? "Keep these settings?" : "Not applied yet"; hint: dp.secs ? "Going back in " + dp.secs : "You get 15 seconds to check it"
    SetTap { tone: "text"; text: dp.secs ? "Go back" : "Discard"; onClicked: dp.secs ? dp.revert() : dp.sync() }
    SetTap { text: dp.secs ? "Keep" : "Apply"; onClicked: dp.secs ? dp.keep() : dp.apply() }
  }
  SetHead { visible: !!dp.m; text: dp.m ? dp.sel + "  •  " + dp.m.description : "" }
  SetPick {
    visible: !!dp.d; first: true; title: "Resolution"
    options: { const seen = []; for (const x of dp.m?.availableModes ?? []) { const r = x.split("@")[0]; if (!seen.includes(r)) seen.push(r) } return seen.map((r) => [r, r.replace("x", " × ")]) }
    value: dp.d?.mode.split("@")[0]
    onPicked: (v) => dp.edit("mode", v + "@" + dp.modes(v)[0].toFixed(2))
  }
  SetPick { visible: !!dp.d; title: "Refresh rate"; options: dp.modes(dp.d?.mode.split("@")[0]).map((x) => [x.toFixed(2), Math.round(x) + " Hz"]); value: dp.d?.mode.split("@")[1]; onPicked: (v) => dp.edit("mode", dp.d.mode.split("@")[0] + "@" + v) }
  SetPick { visible: !!dp.d; title: "Scale"; options: [[1, "100%"], [1.25, "125%"], [1.5, "150%"], [1.6, "160%"], [2, "200%"]]; value: dp.d?.scale; onPicked: (v) => dp.edit("scale", v) }
  SetPick { visible: !!dp.d; title: "Rotation"; options: [[0, "Landscape"], [1, "Portrait left"], [3, "Portrait right"], [2, "Upside down"]]; value: dp.d?.transform; onPicked: (v) => dp.edit("transform", v) }
  SetFlip { visible: !!dp.d; last: dp.mons.length < 2; title: "Main display"; hint: "Shows the dock and volume level"; on: Sys.mainScreen === dp.sel; onToggled: Cfg.set("displays.main", dp.sel) }
  SetFlip { visible: !!dp.d && dp.mons.length > 1; last: true; title: "Use this screen"; on: !(dp.d?.off ?? false); onToggled: if (dp.d.off || map.on.length > 1) dp.edit("off", !dp.d.off) }
  Flow {
    Layout.fillWidth: true; Layout.topMargin: visible ? 6 : 0; spacing: 8; visible: off.count > 0
    Repeater { id: off; model: Object.keys(dp.draft).filter((n) => dp.draft[n].off); SetTap { required property string modelData; tone: "tonal"; icon: "desktop_access_disabled"; size: 20; text: modelData + " is off"; onClicked: dp.sel = modelData } }
  }
}
