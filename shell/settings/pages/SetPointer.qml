import QtQuick
import qs.core
import qs.settings.pieces
// Settings > Mouse and pointer: the pointer theme. The menu only reads the files of the rows in view, so hundreds of themes are fine.
SetRow {
  id: root
  readonly property var all: Sys.cursors
  readonly property var now: all.find((c) => c[0] === Cfg.o.pointer.theme)
  first: true
  title: "Theme"; hint: all.length ? "" : "No pointer themes in ~/.icons or /usr/share/icons"
  CursorPic { visible: !!root.now; path: root.now?.[2] ?? ""; size: 28; color: Theme.dim }
  SetChoice { visible: root.all.length > 0; name: root.title; most: Math.min(300, root.width / 2); options: root.all.map((c) => [c[0], c[1], "", c[2] ?? ""]); value: Cfg.o.pointer.theme; onPicked: (v) => Cfg.set("pointer.theme", v) }
}
