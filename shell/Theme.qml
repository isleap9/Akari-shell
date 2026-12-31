pragma Singleton
import QtQuick
import Quickshell
import "Schema.js" as Schema
import "Scheme.js" as Scheme

// Colours, type and motion. The wallpaper palette is built by Scheme.js from
// OKLCH made for Material 3 tones, with the same dynamic variants as
// Matugen and Caelestia. The old nine-colour array is kept for everything
// that already reads Theme.p; the full set is in Theme.all.
Singleton {
  id: root
  readonly property string source: Cfg.o.theme.source
  readonly property var preset: Schema.THEMES[source] || null
  readonly property string variant: mapVariant(Cfg.o.theme.tone)
  readonly property bool dark: preset ? preset[1] : Cfg.o.theme.mode === "auto" ? (clock.hours < 7 || clock.hours >= 19) : Cfg.o.theme.mode === "dark"

  readonly property var seed: preset ? preset[8] : source === "accent" ? Cfg.o.theme.accent : pick(quant.colors)
  readonly property var generated: Scheme.generateScheme(seed, dark, variant)
  readonly property var p: preset ? preset.slice(2) : schemeP(generated)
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
  readonly property color second: mix(accent, fg, 0.45)      // a quieter accent
  readonly property color ink: all.onPrimary

  // Full Material roles, also written to colors.json for other apps.
  // Roles starting with "on" stay in Theme.all so QML never mistakes them for signal handlers.
  readonly property color background: all.background
  readonly property color surface: all.surface
  readonly property color surfaceDim: all.surfaceDim
  readonly property color surfaceBright: all.surfaceBright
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

  function mapVariant(t) {
    const s = String(t || "tonal").toLowerCase()
    if (s === "neutral" || s === "muted") return "neutral"
    if (s === "vivid" || s === "vibrant") return "vibrant"
    if (s === "tonal" || s === "tonalspot") return "tonalspot"
    if (["expressive", "fidelity", "content", "rainbow", "fruitsalad", "monochrome"].includes(s)) return s
    return "tonalspot"
  }
  function schemeP(s) {
    return [s.surface, s.surfaceContainer, s.surfaceContainerHighest, s.outline, s.onSurface, s.onSurfaceVariant, s.primary, s.warning, s.error]
  }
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
    o.error = p[8]
    return o
  }
  function pick(colors) {
    let best = null, top = -1
    for (const c of colors || []) {
      const v = Scheme.toOklch(c)
      const score = (v.c + 0.002) * (1 - Math.abs(v.l - 0.62))
      if (score > top) { top = score; best = c }
    }
    return best ?? Scheme.lchToHex(0.7, 0.02, -1.7)
  }
  function seedColor(seed) {
    if (seed && typeof seed === "object" && !("r" in seed) && "l" in seed && "c" in seed && "h" in seed)
      return Scheme.lchToHex(seed.l, seed.c, seed.h)
    return seed
  }
  function generate(seed, dark, variant) {
    return schemeP(Scheme.generateScheme(seedColor(seed), dark, mapVariant(variant)))
  }
  function toLch(c) {
    const o = Scheme.toOklch(c)
    return { l: o.l, c: o.c, h: o.h * Math.PI / 180 }
  }
  function lch(L, C, h) { return Scheme.lchToHex(L, C, h) }

  ColorQuantizer { id: quant; depth: 4; rescaleSize: 96; source: root.source === "wallpaper" && Walls.still ? "file://" + Walls.still : "" }
  SystemClock { id: clock; precision: SystemClock.Hours }
}
