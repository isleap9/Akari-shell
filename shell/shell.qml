//@ pragma UseQApplication
import QtQuick
import Quickshell
import Quickshell.Io
import "Schema.js" as Schema

ShellRoot {
  id: root
  property var bars: []
  function bar() { return bars.find((b) => b.hyprMonitor?.focused) ?? bars[0] }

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
    model: Cfg.ready && Cfg.o.dock.on ? Quickshell.screens.filter((s) => Sys.shows(Cfg.o.dock.screens, s)) : []
    Scope { required property var modelData; Dock { screen: modelData } }
  }
  Toasts { screen: Quickshell.screens.find((s) => s.name === Sys.mainScreen) ?? null }
  Osd { screen: Quickshell.screens.find((s) => s.name === Sys.mainScreen) ?? null }
  Prefs { id: prefs }

  // qs -c akari ipc call shell <name> [argument]
  IpcHandler {
    target: "shell"
    function panel(name: string): void { root.bar()?.toggle(name, null) }
    function launch(mode: string): void { root.bar()?.launch(mode) }
    function settings(): void { prefs.toggle() }
    function page(id: string): void { prefs.show(); prefs.go(id) }
    function lock(): void { Sys.lock() }
    function nextWallpaper(): void { Walls.next() }
    function nextBarStyle(): void { const s = Schema.BAR_STYLES.map((x) => x[0]); Cfg.set("bar.style", s[(s.indexOf(Cfg.o.bar.style) + 1) % s.length]) }
    function set(key: string, value: string): void { let v = value; try { v = JSON.parse(value) } catch (e) {} if (typeof v === typeof Cfg.get(key)) Cfg.set(key, v) }
    function get(key: string): string { return JSON.stringify(Cfg.get(key)) }
  }
  Component.onCompleted: { Sys.game; Walls.files; Notifs.count }
}
