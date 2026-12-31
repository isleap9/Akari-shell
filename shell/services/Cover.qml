pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import "../core/Scheme.js" as Scheme

// The accent colours of the album cover, for whatever shows the music. The names are Theme's, so a shared piece takes either one as
// its `hue`. Text and surfaces stay with the theme. Without a cover, or with the setting off, every colour is Theme's own.
Singleton {
  id: root
  readonly property string art: Cfg.o.media.colors ? Media.player?.trackArtUrl ?? "" : ""
  readonly property string store: (Quickshell.env("XDG_CACHE_HOME") || Cfg.home + "/.cache") + "/akari/covers/"
  property string file: ""             // the picture on this computer
  property var seen: null
  readonly property var all: art && seen ? Scheme.scheme(seen.seed, Theme.dark, seen.style) : null

  onArtChanged: {
    get.running = false
    if (/^https?:/.test(art)) { get.from = art; get.to = store + Qt.md5(art); get.running = true; return }
    file = art.startsWith("file:") ? art : art.startsWith("/") ? "file://" + art : ""
    if (!file) seen = null
  }
  // Colours can only be read from a file. Only the current cover is kept.
  Process {
    id: get
    command: ["sh", "-c", "d=$(dirname \"$2\"); mkdir -p \"$d\" && { [ -s \"$2\" ] || { curl -fsSL --proto '=http,https' --connect-timeout 5 --max-time 15 --max-filesize 8M -o \"$2.part\" -- \"$1\" && mv \"$2.part\" \"$2\"; }; } && find \"$d\" -maxdepth 1 -type f ! -name \"$(basename \"$2\")\" -delete", "cover", from, to]
    property string from
    property string to
    onExited: (code) => { if (from !== root.art) return; if (code === 0) root.file = "file://" + to; else { root.file = ""; root.seen = null } }
  }
  ColorQuantizer { depth: 10; rescaleSize: 128; source: root.file; onColorsChanged: { const a = root.art ? Scheme.analyse(colors) : null; if (a) root.seen = a } }

  property color accent: all?.primary ?? Theme.accent
  property color ink: all?.onPrimary ?? Theme.ink
  property color second: all?.secondary ?? Theme.second
  property color primaryC: all?.primaryContainer ?? Theme.primaryC
  property color primaryInk: all?.onPrimaryContainer ?? Theme.primaryInk
  property color secondC: all?.secondaryContainer ?? Theme.secondC
  property color secondInk: all?.onSecondaryContainer ?? Theme.secondInk
  property color thirdC: all?.tertiaryContainer ?? Theme.thirdC
  property color thirdInk: all?.onTertiaryContainer ?? Theme.thirdInk
  Behavior on accent { Fade {} }
  Behavior on ink { Fade {} }
  Behavior on second { Fade {} }
  Behavior on primaryC { Fade {} }
  Behavior on primaryInk { Fade {} }
  Behavior on secondC { Fade {} }
  Behavior on secondInk { Fade {} }
  Behavior on thirdC { Fade {} }
  Behavior on thirdInk { Fade {} }
  component Fade: ColorAnimation { duration: Theme.ms(500) }
}
