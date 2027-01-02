import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.settings.pieces
// Settings > Windows: how and where the windows of an app open. Click an app to see its rules.
ColumnLayout {
  id: root
  spacing: 2
  readonly property var rules: HyprConf.appRules
  property string open: ""             // the first class of the app that is unfolded
  readonly property var screens: Sys.monitors.filter((m) => !m.disabled).map((m) => [m.name, m.name + (m.model ? ", " + m.model : "")])
  function put(list) { Cfg.set("win.rules", list) }
  function edit(i, what) { put(rules.map((r, k) => k === i ? Object.assign({}, r, what) : r)) }
  function told(r) {
    const out = [], home = HyprConf.spaceOf(r.c)
    if (r.as) out.push(({ float: "Floating", maximize: "Maximised", fullscreen: "Fullscreen" })[r.as])
    if (!home && r.space) out.push("Workspace " + r.space); else if (!home && r.screen) out.push(r.screen)
    if (r.see < 100) out.push(r.see + "% opaque")
    if (r.awake) out.push("Keeps the screen on")
    if (r.hide) out.push("Hidden when sharing")
    return out.join(", ") || "Nothing chosen yet"
  }
  // Windows that are open now tell their class themselves. For the others the desktop entry says it, or its name does.
  function choices() {
    const taken = (c) => rules.some((r) => r.c.some((x) => x.toLowerCase() === c.toLowerCase())), seen = {}, now = [], more = []
    for (const w of ToplevelManager.toplevels.values) {
      const c = w.appId, e = Sys.entryFor(c)
      if (!c || seen[c] || taken(c) || c === "org.quickshell") continue
      seen[c] = true; if (e) seen[e.id] = true
      now.push([JSON.stringify([e?.name ?? c, c]), e?.name ?? c, e?.icon ?? "", "Open now"])
    }
    for (const a of DesktopEntries.applications.values) {
      const c = [a.startupClass, a.id].filter((x, i, l) => x && l.indexOf(x) === i)
      if (a.noDisplay || seen[a.id] || c.some(taken)) continue
      more.push([JSON.stringify([a.name].concat(c)), a.name, a.icon, a.comment || a.genericName || ""])
    }
    const by = (a, b) => a[1].localeCompare(b[1])
    return now.sort(by).concat(more.sort(by))
  }
  Repeater {
    model: root.rules.length
    ColumnLayout {
      id: app
      required property int index
      readonly property var r: root.rules[index] ?? ({ n: "", c: [""], see: 100 })
      readonly property bool wide: root.open === r.c[0]
      readonly property string home: HyprConf.spaceOf(r.c)
      spacing: 2
      SetRow {
        first: app.index === 0; title: app.r.n; hint: root.told(app.r)
        icon: app.wide ? "expand_less" : "expand_more"
        tap: true; onClicked: root.open = app.wide ? "" : app.r.c[0]
        Accessible.role: Accessible.Button
        SetTap { icon: "delete"; label: "Remove " + app.r.n; tone: "text"; ink: Theme.bad; pad: 4; toggle: true; onClicked: root.put(root.rules.filter((x, k) => k !== app.index)) }
      }
      SetPick { visible: app.wide; title: "Opens"; hint: "Its dialogs stay as they are"; options: [["", "As usual"], ["float", "Floating"], ["maximize", "Maximised"], ["fullscreen", "Fullscreen"]]; value: app.r.as; onPicked: (v) => root.edit(app.index, { as: v }) }
      SetPick { visible: app.wide && app.r.as === "float"; title: "Size"; options: [[0, "Its own"], [40, "Small"], [60, "Medium"], [80, "Large"]]; value: app.r.size; onPicked: (v) => root.edit(app.index, { size: v }) }
      SetRow { visible: app.wide && !!app.home; title: "Workspace"; hint: "It has a space of its own while a shortcut opens that" }
      SetPick { visible: app.wide && !app.home; title: "Workspace"; options: [[0, "The one you're on"]].concat([1, 2, 3, 4, 5, 6, 7, 8, 9, 10].map((n) => [n, String(n)])); value: app.r.space; onPicked: (v) => root.edit(app.index, { space: v }) }
      SetFlip { visible: app.wide && !app.home && app.r.space > 0; title: "Stay where you are"; hint: "Off goes to that workspace when it opens"; on: app.r.stay; onToggled: root.edit(app.index, { stay: !app.r.stay }) }
      SetPick { visible: app.wide && !app.home && !app.r.space && (root.screens.length > 1 || !!app.r.screen); title: "Screen"; options: [["", "The one you're on"]].concat(root.screens, app.r.screen && !root.screens.some((s) => s[0] === app.r.screen) ? [[app.r.screen, app.r.screen + ", not connected"]] : []); value: app.r.screen; onPicked: (v) => root.edit(app.index, { screen: v }) }
      SetSlide { visible: app.wide; title: "Opacity"; from: 0.3; to: 1; step: 0.05; value: app.r.see / 100; onMoved: (v) => root.edit(app.index, { see: Math.round(v * 100) }) }
      SetFlip { visible: app.wide; title: "Keep the screen on"; hint: "While you are in it"; on: app.r.awake; onToggled: root.edit(app.index, { awake: !app.r.awake }) }
      SetFlip { visible: app.wide; title: "Hide from screen sharing"; hint: "Others, recordings and screenshots see it black"; on: app.r.hide; onToggled: root.edit(app.index, { hide: !app.r.hide }) }
    }
  }
  SetPop {
    id: more
    first: !root.rules.length; last: true; icon: "add"; title: "Add an app"; hint: "Rules count from the next window it opens"; tall: 400
    body: SetApps { options: root.choices(); onPicked: (v) => { const a = JSON.parse(v); root.put(root.rules.concat([{ n: a[0], c: a.slice(1) }])); root.open = a[1]; more.close() } }
  }
}
