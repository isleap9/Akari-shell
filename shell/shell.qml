//@ pragma UseQApplication
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Services.SystemTray
import qs.bar
import qs.core
import qs.desktop
import qs.game
import qs.hello
import qs.lock
import qs.notifications
import qs.services
import qs.settings
import qs.shot
import "core/Schema.js" as Schema

ShellRoot {
  id: root
  property var bars: []
  // The bar on the screen you're using. Panels left open on other screens close.
  function bar() {
    if (Sys.locked) return null
    const now = bars.find((b) => b.screen?.name === Hyprland.focusedMonitor?.name) ?? bars[0]
    for (const b of bars) if (b !== now && b.panel) b.close()
    return now
  }
  function screenFor(name) { return Quickshell.screens.find((s) => s.name === name) ?? Quickshell.screens.find((s) => s.name === Sys.mainScreen) ?? null }

  Variants { model: Quickshell.screens; Scope { required property var modelData; Wall { screen: modelData } } }
  Variants {
    model: Cfg.ready ? Quickshell.screens.filter((s) => Sys.shows(Cfg.o.bar.screens, s)) : []
    Scope {
      required property var modelData
      Bar {
        id: b
        screen: modelData
        onSettings: prefs.show()
        Component.onCompleted: root.bars = root.bars.concat([b])
        Component.onDestruction: root.bars = root.bars.filter((x) => x !== b)
      }
    }
  }
  Variants {
    model: Cfg.ready && Cfg.o.dock.on ? Quickshell.screens.filter((s) => Sys.shows(Cfg.o.dock.screens, s) && !Sys.shows(Cfg.o.bar.screens, s)) : []
    Scope { required property var modelData; Dock { screen: modelData } }
  }
  Toasts { screen: root.screenFor(Cfg.o.notif.screen === "focused" ? Notifs.on : "") }
  ShotCard {}
  Variants { model: Shots.drafts; Editor {} }
  Osd { screen: Quickshell.screens.find((s) => s.name === Sys.mainScreen) ?? null }
  Prefs { id: prefs }
  Hello { id: helloScreen }
  GameBar { id: gameBar }
  Loader { source: "lock/Lock.qml" }        // stays empty if this Quickshell can't check passwords
  Loader { source: "lock/Polkit.qml" }      // stays empty if this Quickshell has no polkit agent

  // qs -c akari ipc call shell <name> [argument]
  IpcHandler {
    target: "shell"
    function panel(name: string): void { root.bar()?.toggle(name === "calendar" ? "dashboard" : name, null) }      // its old name, for shortcuts made by hand
    function close(): void { root.bar()?.close() }
    function tray(id: string): void { const i = SystemTray.items.values.find((x) => x.id.toLowerCase() === id.toLowerCase()); if (i) root.bar()?.trayMenu(i, null) }
    function dash(tab: string): void { root.bar()?.dash(tab, null) }
    function record(what: string): void { if (what === "stop") Recorder.stop(); else Recorder.toggle(what === "area", Hyprland.focusedMonitor?.name) }
    function gamebar(): void { gameBar.toggle() }
    function shot(what: string): void { Shots.take(what) }
    function grab(what: string): void { Sys.grab(what) }
    // start, stop, cancel, or nothing to switch between the first two.
    function dictate(what: string): void { if (what === "start") Dictate.start(false); else if (what === "stop") Dictate.stop(); else if (what === "cancel") Dictate.cancel(); else Dictate.toggle(false) }
    function brightness(step: string): void { Bright.step(Number(step) / 100, Hyprland.focusedMonitor?.name) }
    function looks(name: string): void { Presets.use(name) }
    function saveLook(name: string): void { Presets.save(name) }
    function dropLook(name: string): void { Presets.drop(name) }
    function preset(id: string): void { if (id === "before" ? Object.keys(Cfg.o.saved).length > 0 : !!Schema.PRESETS[id]) Cfg.preset(id) }
    function arrange(): void { Desk.edit = !Desk.edit }
    function launch(mode: string): void { root.bar()?.launch(mode) }
    function settings(): void { prefs.toggle() }
    function page(id: string): void { prefs.show(); prefs.go(id) }
    function hello(page: string): void { helloScreen.show(page) }
    function lock(): void { Sys.lock() }
    function nextWallpaper(): void { Walls.next() }
    function barStyle(look: string): void { if (Schema.BAR_LOOKS.includes(look)) Cfg.wear(look) }
    function nextBarStyle(): void { const s = Schema.BAR_LOOKS; Cfg.wear(s[(s.indexOf(Cfg.barLook) + 1) % s.length]) }
    function set(key: string, value: string): void { let v = value; try { v = JSON.parse(value) } catch (e) {} if (typeof v === typeof Cfg.get(key)) Cfg.set(key, v) }
    function get(key: string): string { return JSON.stringify(Cfg.get(key)) }
    // Your own theme files, read again. The answer is what was known before that.
    function themes(): string { Themes.scan(); const o = {}; for (const k in Themes.all) o[k] = Themes.all[k][0]; return JSON.stringify(o) }
    function presets(): string { const o = {}; for (const k in Schema.PRESETS) o[k] = Schema.PRESETS[k][0]; return JSON.stringify(o) }
    // Generated bars, read again. The answer is what was known before that.
    function bars(): string { Bars.scan(); const o = {}; for (const k in Bars.all) o[k] = Bars.all[k].name; return JSON.stringify(o) }
    function checkBar(text: string): string { return Bars.check(text).join("\n") }
    function wearBar(id: string): void { Bars.wear(id) }
    // What the settings are: every row of Schema.js whose key starts with this.
    function describe(prefix: string): string {
      const out = []
      for (const p of Schema.PAGES) for (const g of p.groups) for (const r of g.rows) if (r.k.startsWith(prefix)) out.push({ key: r.k, name: r.n, hint: r.s, group: p.n + ", " + g.n, type: r.t, options: r.o === "corners" ? Sys.options(r.o) : r.o, min: r.min, max: r.max, step: r.step, unit: r.u, when: r.when, initial: r.d, now: Cfg.get(r.k) })
      return JSON.stringify(out)
    }
    function dump(): string { return JSON.stringify(Cfg.o) }
  }
  // Hyprland tells when this key goes down and up. Only there while a shortcut uses it: a second Akari asking for the same name would crash.
  LazyLoader {
    active: Cfg.ready && Cfg.o.keys.some((b) => b.k && b.a === "dictate")
    GlobalShortcut { appid: "akari"; name: "dictate"; description: "Dictate"; onPressed: Dictate.press(); onReleased: Dictate.release() }
  }
  Component.onCompleted: { Sys.game; Walls.files; Notifs.count; Reminders.all; Updates.count; Weather.now; Presets.names; Themes.all; Eq.bands; Together.on }
}
