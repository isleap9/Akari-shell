import QtQuick
import QtQuick.Layouts
import qs.core
import qs.services
import qs.settings.pages
import qs.settings.pieces
import "../core/Schema.js" as Schema
// The custom blocks by the name Places.js gives them, and what the links to sub-pages say about them.
Item {
  id: root
  visible: false
  property bool glued: false           // a group continues right under the block
  signal go(string id)
  readonly property var of: ({ preview: preview, wallpaper: wallpaper, themes: themes, fonts: fonts, looks: looks, desktop: desktop, depth: depth, power: power, login: login,
    network: network, bluetooth: bluetooth, sound: sound, mixer: mixer, dictation: dictation, equaliser: equaliser, displays: displays, pointer: pointer, keybinds: keybinds, updates: updates, notifApps: notifApps, appRules: appRules, sites: sites, barLook: barLook, barWidgets: barWidgets, bars: bars, barDrawn: barDrawn, dock: dock, launcherHero: launcherHero, launcher: launcher, ai: ai, skills: skills, about: about })
  readonly property var status: ({
    fonts: Cfg.o.fonts.ui + ", " + Cfg.o.fonts.size + " px",
    looks: Presets.names.length ? Presets.names.length + " saved" : undefined,
    mixer: Sys.streams.length ? Sys.streams.length + (Sys.streams.length === 1 ? " app" : " apps") + " playing audio" : "No apps playing audio",
    dictation: !Dictate.known ? undefined : !Dictate.ready ? "Not set up yet" : Dictate.keys || "No shortcut yet",
    keybinds: Cfg.o.keys.length + " shortcuts",
    keyboard: Sys.layouts.map((l) => Schema.LAYOUTS.find((x) => x[0] === l)?.[1] ?? l).join(", "),
    bar: (Schema.PRESETS[Cfg.barLook]?.[0] ?? Bars.all[Bars.worn]?.name ?? "Your own") + ", " + (Schema.EDGES.find((e) => e[0] === Cfg.o.bar.edge)?.[1] ?? "").toLowerCase() + (Cfg.o.bar.hide ? ", hides itself" : ""),
    barShape: Cfg.o.bar.size + " px thick, " + Cfg.o.bar.radius + " px round",
    barOpening: (Cfg.o.bar.style === "island" ? Cfg.o.bar.islandHover : Cfg.o.bar.hover) ? "By pointing or clicking" : "By clicking",
    barWave: Cfg.o.bar.wave ? "On" : "Off",
    barMade: Bars.worn ? "Wearing " + (Bars.all[Bars.worn]?.name ?? Bars.worn) : !Schema.BAR_LOOKS.includes(Cfg.barLook) && Schema.PRESETS[Cfg.barLook] ? "Wearing " + Schema.PRESETS[Cfg.barLook][0] : undefined,
    dashboard: Cfg.o.dashboard.enabled ? "Enabled" : "Disabled",
    dock: Cfg.o.dock.on ? Cfg.o.dock.pinned.length + " pinned" + (Cfg.o.dock.hide ? ", hides itself" : "") : "Off",
    launcher: (Cfg.o.launcher.style === "list" ? "List" : Cfg.o.launcher.columns + " by " + Cfg.o.launcher.rows) + (Cfg.o.launcher.hidden.length ? ", " + Cfg.o.launcher.hidden.length + " hidden" : ""),
    appRules: Sys.appRules.length ? Sys.appRules.length + (Sys.appRules.length === 1 ? " app" : " apps") : undefined,
    sites: Web.all.length ? Web.all.map((s) => s.name).join(", ") : undefined,
    notifications: Cfg.o.notif.dnd ? "Do not disturb is on" : Object.keys(Cfg.o.notif.apps).length ? Object.keys(Cfg.o.notif.apps).length + (Object.keys(Cfg.o.notif.apps).length === 1 ? " app" : " apps") + " with a rule of its own" : undefined
  })
  Component { id: preview; SetPreview { onGo: (id) => root.go(id) } }
  Component { id: wallpaper; SetWalls {} }
  Component { id: themes; SetThemes {} }
  Component { id: fonts; SetFonts {} }
  Component { id: looks; SetLooks {} }
  Component { id: desktop; SetDesktop {} }
  Component { id: depth; SetDepth {} }
  Component { id: power; SetPower {} }
  Component { id: login; SetLogin { last: !root.glued } }
  Component { id: network; SetNetwork {} }
  Component { id: bluetooth; SetBluetooth {} }
  Component { id: sound; SetSound {} }
  Component { id: mixer; SetMixer {} }
  Component { id: dictation; SetDictate { onGo: (id) => root.go(id) } }
  Component { id: equaliser; SetEq {} }
  Component { id: displays; SetScreens {} }
  Component { id: pointer; SetPointer { last: !root.glued } }
  Component { id: keybinds; SetKeys {} }
  Component { id: updates; SetUpdates {} }
  Component { id: notifApps; SetNotifs {} }
  Component { id: appRules; SetRules {} }
  Component { id: sites; SetSites { onGo: (id) => root.go(id) } }
  Component { id: barLook; SetBarLook { onGo: (id) => root.go(id) } }
  Component { id: barWidgets; SetBar { onGo: (id) => root.go(id) } }
  Component { id: bars; SetBars {} }
  Component {
    id: barDrawn
    GridLayout {
      columns: 2; columnSpacing: 8; rowSpacing: 8; uniformCellWidths: true
      Repeater { model: Object.keys(Schema.PRESETS).filter((k) => !Schema.BAR_LOOKS.includes(k)).map((k) => [k, Schema.PRESETS[k][0]]); SetShape {} }
    }
  }
  Component { id: dock; SetDock {} }
  Component { id: launcherHero; SetHero {} }
  Component { id: launcher; SetLauncher {} }
  Component { id: ai; SetAi { last: !root.glued } }
  Component { id: skills; SetSkills {} }
  Component { id: about; SetAbout {} }
}
