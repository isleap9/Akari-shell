pragma Singleton
import QtQuick
import Quickshell
import qs.services
import "Scheme.js" as Scheme

// Colours, type and motion. Scheme.js makes the colours, from the wallpaper or the accent, the way Material 3 and Caelestia do.
// Theme.all has every role. Theme.p is the short list of nine that the ready-made themes in Themes.qml are written in.
Singleton {
  id: root
  readonly property var preset: Themes.all[Cfg.o.theme.source] || null
  readonly property string source: preset || Cfg.o.theme.source === "accent" ? Cfg.o.theme.source : "wallpaper"      // a theme that is gone gives way to the wallpaper
  property var seen: null              // what the wallpaper looks like: its seed, and the light and style that suit it
  readonly property bool ready: Themes.ready && (!!preset || !!seen || !Walls.still)
  readonly property string style: ({ auto: seen?.style, tonal: "tonalspot", vivid: "vibrant" })[Cfg.o.theme.tone] ?? Cfg.o.theme.tone
  readonly property bool wantsDark: {
    const m = Cfg.o.theme.mode
    return m === "wallpaper" ? seen?.dark ?? true : m === "auto" ? clock.hours < 7 || clock.hours >= 19 : m === "dark"
  }
  readonly property bool dark: preset ? preset[1] : wantsDark

  readonly property var generated: scheme(preset ? preset[8] : source)
  readonly property var p: preset ? preset.slice(2) : short(generated)
  readonly property var all: preset ? presetRoles(p, dark, generated) : generated

  property color bg: p[0]
  property color card: opacity < 1 ? tint(Qt.color(p[1]), 0.55) : p[1]      // lets the blur through a see-through panel
  property color ctl: p[2]
  property color line: p[3]
  property color fg: p[4]
  property color dim: p[5]
  property color accent: p[6]
  property color warn: p[7]
  property color bad: p[8]

  // Material tonal roles. xC is a container colour and xInk is what sits on it.
  readonly property color low: all.surfaceContainerLow
  readonly property color high: all.surfaceContainerHigh
  readonly property color faint: all.outlineVariant
  property color primaryC: all.primaryContainer
  readonly property color primaryInk: all.onPrimaryContainer
  property color secondC: all.secondaryContainer
  readonly property color secondInk: all.onSecondaryContainer
  readonly property color third: all.tertiary
  property color thirdC: all.tertiaryContainer
  readonly property color thirdInk: all.onTertiaryContainer
  readonly property color badC: all.errorContainer
  readonly property color badInk: all.onErrorContainer
  readonly property color second: all.secondary      // a quieter accent
  readonly property color ink: all.onPrimary

  // Full Material roles, also written to colors.json for other apps.
  // Roles starting with "on" stay in Theme.all so QML never mistakes them for signal handlers.
  readonly property color background: all.background
  readonly property color surface: all.surface
  readonly property color surfaceDim: all.surfaceDim
  readonly property color surfaceBright: all.surfaceBright
  readonly property color scrim: all.scrim
  readonly property color surfaceContainerLowest: all.surfaceContainerLowest
  readonly property color surfaceContainerLow: all.surfaceContainerLow
  readonly property color surfaceContainer: all.surfaceContainer
  readonly property color surfaceContainerHigh: all.surfaceContainerHigh
  readonly property color surfaceContainerHighest: all.surfaceContainerHighest
  readonly property color outline: all.outline
  readonly property color outlineVariant: all.outlineVariant
  readonly property color inverseSurface: all.inverseSurface
  readonly property color inverseOnSurface: all.inverseOnSurface
  readonly property color inversePrimary: all.inversePrimary
  readonly property color primary: all.primary
  readonly property color primaryContainer: all.primaryContainer
  readonly property color secondary: all.secondary
  readonly property color secondaryContainer: all.secondaryContainer
  readonly property color tertiary: all.tertiary
  readonly property color tertiaryContainer: all.tertiaryContainer
  readonly property color error: all.error
  readonly property color errorContainer: all.errorContainer
  readonly property color success: all.success
  readonly property color successContainer: all.successContainer
  readonly property color warning: all.warning
  readonly property color warningContainer: all.warningContainer

  Behavior on primaryC { Fade {} }
  Behavior on secondC { Fade {} }
  Behavior on thirdC { Fade {} }
  Behavior on bg { Fade {} }
  Behavior on card { Fade {} }
  Behavior on ctl { Fade {} }
  Behavior on line { Fade {} }
  Behavior on fg { Fade {} }
  Behavior on dim { Fade {} }
  Behavior on accent { Fade {} }
  Behavior on warn { Fade {} }
  Behavior on bad { Fade {} }
  component Fade: ColorAnimation { duration: root.ms(400) }

  readonly property string font: Cfg.o.fonts.ui
  readonly property int size: Cfg.o.fonts.size
  readonly property int radius: Cfg.o.look.radius
  readonly property int inner: Math.max(0, radius - 10)
  readonly property int gap: Cfg.o.look.gap
  readonly property real opacity: Cfg.o.look.opacity / 100
  readonly property color glass: tint(bg, opacity)      // for backgrounds that sit straight on the screen
  readonly property real bounce: Cfg.o.motion.bounce / 35      // 1 is Material's own

  function ms(n) { return Math.round(n * Cfg.o.motion.speed / 100) }
  function tint(c, a) { return Qt.rgba(c.r, c.g, c.b, a) }
  function mix(a, b, t) { a = Qt.color(a); b = Qt.color(b); return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1) }

  // The scheme for "wallpaper", "accent" or a colour.
  function scheme(from) {
    if (preset && from === preset[8]) return Scheme.scheme(from, preset[1], Cfg.o.theme.tone === "auto" ? "tonalspot" : style)      // a ready-made theme ignores the wallpaper
    return Scheme.scheme(from === "wallpaper" ? seen?.seed ?? "#4285f4" : from === "accent" ? Cfg.o.theme.accent : from, wantsDark, style)
  }
  function short(s) { return [s.surface, s.surfaceContainer, s.surfaceContainerHighest, s.outline, s.onSurface, s.onSurfaceVariant, s.primary, s.warning, s.error] }
  function presetRoles(p, dark, g) {
    const o = Object.assign({}, g)
    o.background = p[0]; o.surface = p[0]; o.surfaceDim = p[0]; o.surfaceContainerLowest = p[0]
    o.surfaceContainerLow = Scheme.mixHex(p[0], p[1], 0.5)
    o.surfaceContainer = p[1]
    o.surfaceContainerHigh = Scheme.mixHex(p[1], p[2], 0.5)
    o.surfaceContainerHighest = p[2]
    o.onBackground = p[4]; o.onSurface = p[4]; o.onSurfaceVariant = p[5]
    o.outline = p[3]; o.outlineVariant = Scheme.mixHex(p[2], p[3], 0.3)
    o.primary = p[6]; o.onPrimary = dark ? p[0] : "#ffffff"
    o.secondary = Scheme.mixHex(p[6], p[4], 0.45)
    o.error = p[8]
    return o
  }
  // 1024 samples that each stand for an equal part of the picture. The old colours stay until the new ones are known.
  ColorQuantizer { depth: 10; rescaleSize: 128; source: Walls.still ? "file://" + Walls.still : ""; onColorsChanged: { const a = Scheme.analyse(colors); if (a) root.seen = a } }
  SystemClock { id: clock; precision: SystemClock.Hours }
}
