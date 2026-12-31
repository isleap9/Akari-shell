import QtQuick
import "Schema.js" as Schema
// The custom blocks by the name Places.js gives them, and what the links to sub-pages say about them.
Item {
  id: root
  visible: false
  property bool glued: false           // a group continues right under the block
  signal go(string id)
  readonly property var of: ({ preview: preview, wallpaper: wallpaper, themes: themes, fonts: fonts, looks: looks, desktop: desktop, power: power, login: login,
    network: network, bluetooth: bluetooth, sound: sound, mixer: mixer, equaliser: equaliser, displays: displays, pointer: pointer, keybinds: keybinds, updates: updates, bar: bar, dock: dock, launcherHero: launcherHero, launcher: launcher, ai: ai, skills: skills, about: about })
  readonly property var status: ({
    fonts: Cfg.o.fonts.ui + ", " + Cfg.o.fonts.size + " px",
    looks: Presets.names.length ? Presets.names.length + " saved" : undefined,
    mixer: Sys.streams.length ? Sys.streams.length + (Sys.streams.length === 1 ? " app" : " apps") + " playing audio" : "No apps playing audio",
    keybinds: Cfg.o.keys.length + " shortcuts",
    keyboard: Sys.layouts.map((l) => Schema.LAYOUTS.find((x) => x[0] === l)?.[1] ?? l).join(", "),
    bar: (Schema.BAR_STYLES.find((s) => s[0] === Cfg.o.bar.style)?.[1] ?? "") + ", " + (Schema.EDGES.find((e) => e[0] === Cfg.o.bar.edge)?.[1] ?? "").toLowerCase() + (Cfg.o.bar.hide ? ", hides itself" : ""),
    dashboard: Cfg.o.dashboard.enabled ? "Enabled" : "Disabled",
    dock: Cfg.o.dock.on ? Cfg.o.dock.pinned.length + " pinned" + (Cfg.o.dock.hide ? ", hides itself" : "") : "Off",
    launcher: (Cfg.o.launcher.style === "list" ? "List" : Cfg.o.launcher.columns + " by " + Cfg.o.launcher.rows) + (Cfg.o.launcher.hidden.length ? ", " + Cfg.o.launcher.hidden.length + " hidden" : ""),
    notifications: Cfg.o.notif.dnd ? "Do not disturb is on" : undefined
  })
  Component { id: preview; SetPreview { onGo: (id) => root.go(id) } }
  Component { id: wallpaper; SetWalls {} }
  Component { id: themes; SetThemes {} }
  Component { id: fonts; SetFonts {} }
  Component { id: looks; SetLooks {} }
  Component { id: desktop; SetDesktop {} }
  Component { id: power; SetPower {} }
  Component { id: login; SetLogin { last: !root.glued } }
  Component { id: network; SetNetwork {} }
  Component { id: bluetooth; SetBluetooth {} }
  Component { id: sound; SetSound {} }
  Component { id: mixer; SetMixer {} }
  Component { id: equaliser; SetEq {} }
  Component { id: displays; SetScreens {} }
  Component { id: pointer; SetPointer { last: !root.glued } }
  Component { id: keybinds; SetKeys {} }
  Component { id: updates; SetUpdates {} }
  Component { id: bar; SetBar {} }
  Component { id: dock; SetDock {} }
  Component { id: launcherHero; SetHero {} }
  Component { id: launcher; SetLauncher {} }
  Component { id: ai; SetAi { last: !root.glued } }
  Component { id: skills; SetSkills {} }
  Component { id: about; SetAbout {} }
}
