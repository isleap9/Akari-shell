pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
// The widgets on the wallpaper. Each is { id, t: kind, x, y, s }: x and y from 0 to 1 across the free space, s is the scale.
Singleton {
  id: root
  property bool edit: false
  readonly property var kinds: [["clock", "Clock", "schedule"], ["weather", "Weather", "partly_cloudy_day"], ["media", "Music", "music_note"], ["system", "System", "speed"],
    ["calendar", "Calendar", "calendar_month"], ["todo", "To do", "task_alt"], ["notes", "Notes", "edit_note"], ["wave", "Visualiser", "graphic_eq"], ["lyrics", "Lyrics", "lyrics"], ["photo", "Picture", "image"]]
  readonly property var items: Cfg.o.desk.items
  function put(id, d) { Cfg.set("desk.items", items.map((i) => i.id === id ? Object.assign({}, i, d) : i)) }
  function add(t) { Cfg.set("desk.items", items.concat([{ id: Date.now(), t: t, x: 0.5, y: 0.5, s: 1 }])) }
  function drop(id) { Cfg.set("desk.items", items.filter((i) => i.id !== id)) }
  function has(t) { return Cfg.ready && Cfg.o.desk.on && items.some((i) => i.t === t) }
  // Rough load for the System widget, measured only while one is on the desktop.
  Binding { target: Sys; property: "watch"; value: root.has("system") }
}
