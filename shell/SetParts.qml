import QtQuick
import "Schema.js" as Schema
// The custom blocks by the name Places.js gives them, and what the links to sub-pages say about them.
Item {
  id: root
  visible: false
  property bool glued: false           // a group continues right under the block
  signal go(string id)
  readonly property var of: ({ preview: preview, wallpaper: wallpaper, themes: themes, fonts: fonts, looks: looks, desktop: desktop, power: power, login: login })
  readonly property var status: ({
    fonts: Cfg.o.fonts.ui + ", " + Cfg.o.fonts.size + " px",
    looks: Presets.names.length ? Presets.names.length + " saved" : undefined
  })
  Component { id: preview; SetPreview { onGo: (id) => root.go(id) } }
  Component { id: wallpaper; SetWalls {} }
  Component { id: themes; SetThemes {} }
  Component { id: fonts; SetFonts {} }
  Component { id: looks; SetLooks {} }
  Component { id: desktop; SetDesktop {} }
  Component { id: power; SetPower {} }
  Component { id: login; SetLogin { last: !root.glued } }
}
