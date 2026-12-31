pragma Singleton
import QtQuick
import Quickshell
import "Schema.js" as Schema

// Colours, type and motion. Wallpaper colours are worked out here in OKLCH,
// so every generated theme keeps the same contrast whatever the picture is.
Singleton {
  id: root
  readonly property string source: Cfg.o.theme.source
  readonly property var preset: Schema.THEMES[source] || null
  readonly property bool dark: preset ? preset[1] : Cfg.o.theme.mode === "auto" ? (clock.hours < 7 || clock.hours >= 19) : Cfg.o.theme.mode === "dark"
  readonly property var p: preset ? preset.slice(2) : generate(source === "accent" ? toLch(Qt.color(Cfg.o.theme.accent)) : pick(quant.colors), dark, Cfg.o.theme.tone)

  property color bg: p[0]
  property color card: opacity < 1 ? tint(Qt.color(p[1]), 0.55) : p[1]      // lets the blur through a see-through panel
  property color ctl: p[2]
  property color line: p[3]
  property color fg: p[4]
  property color dim: p[5]
  property color accent: p[6]
  property color warn: p[7]
  property color bad: p[8]
  // Material tonal roles, worked out from the palette above so every theme gets them.
  // xC is a container colour and xInk is what sits on it.
  readonly property var k: roles(p, dark)
  property color low: k.low
  property color high: k.high
  property color faint: k.faint
  property color primaryC: k.primaryC
  property color primaryInk: k.primaryInk
  property color secondC: k.secondC
  property color secondInk: k.secondInk
  property color third: k.third
  readonly property color second: mix(accent, fg, 0.45)      // a quieter accent
  property color thirdC: k.thirdC
  property color thirdInk: k.thirdInk
  property color badC: k.badC
  property color badInk: k.badInk
  Behavior on primaryC { Fade {} }
  Behavior on secondC { Fade {} }
  Behavior on thirdC { Fade {} }
  function mix(a, b, t) { a = Qt.color(a); b = Qt.color(b); return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1) }
  function roles(p, dark) {
    const a = toLch(Qt.color(p[6])), h = a.h, h3 = h + 1.05, c = Math.min(1, a.c / 0.07)      // greyscale themes stay grey
    const s = (d, l) => dark ? d : l
    return {
      low: mix(p[0], p[1], 0.5), high: mix(p[1], p[2], 0.5), faint: mix(p[2], p[3], 0.3),
      primaryC: lch(s(0.41, 0.89), s(0.085, 0.06) * c, h), primaryInk: lch(s(0.93, 0.3), s(0.04, 0.1) * c, h),
      secondC: lch(s(0.355, 0.905), s(0.036, 0.032) * c, h), secondInk: lch(s(0.92, 0.32), s(0.022, 0.05) * c, h),
      third: lch(s(0.83, 0.47), 0.09 * c, h3), thirdC: lch(s(0.41, 0.89), s(0.075, 0.055) * c, h3), thirdInk: lch(s(0.93, 0.3), s(0.035, 0.08) * c, h3),
      badC: lch(s(0.4, 0.9), s(0.12, 0.05), 0.45), badInk: lch(s(0.93, 0.35), s(0.035, 0.13), 0.45)
    }
  }
  readonly property color ink: preset ? (dark ? bg : "#ffffff") : bg
  Behavior on bg { Fade {} }
  Behavior on card { Fade {} }
  Behavior on ctl { Fade {} }
  Behavior on line { Fade {} }
  Behavior on fg { Fade {} }
  Behavior on dim { Fade {} }
  Behavior on accent { Fade {} }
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

  function toLch(c) {
    const f = (v) => v <= 0.04045 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4)
    const r = f(c.r), g = f(c.g), b = f(c.b)
    const l = Math.cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b)
    const m = Math.cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b)
    const s = Math.cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b)
    const A = 1.9779984951 * l - 2.428592205 * m + 0.4505937099 * s, B = 0.0259040371 * l + 0.7827717662 * m - 0.808675766 * s
    return { l: 0.2104542553 * l + 0.793617785 * m - 0.0040720468 * s, c: Math.hypot(A, B), h: Math.atan2(B, A) }
  }
  function lch(L, C, h) {
    // Lower the chroma until the colour fits in sRGB.
    for (let c = C; ; c -= 0.005) {
      const a = Math.max(0, c) * Math.cos(h), b = Math.max(0, c) * Math.sin(h)
      const l = Math.pow(L + 0.3963377774 * a + 0.2158037573 * b, 3), m = Math.pow(L - 0.1055613458 * a - 0.0638541728 * b, 3), s = Math.pow(L - 0.0894841775 * a - 1.291485548 * b, 3)
      const v = [4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s, -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s, -0.0041960863 * l - 0.7034186147 * m + 1.707614701 * s]
      if (c <= 0 || v.every((x) => x > -0.001 && x < 1.001)) {
        const g = v.map((x) => { x = Math.min(1, Math.max(0, x)); return x <= 0.0031308 ? 12.92 * x : 1.055 * Math.pow(x, 1 / 2.4) - 0.055 })
        return String(Qt.rgba(g[0], g[1], g[2], 1))
      }
    }
  }
  function pick(colors) {
    let best = { l: 0.7, c: 0.02, h: -1.7 }, top = 0
    for (const c of colors || []) { const v = toLch(c), score = v.c * (1 - Math.abs(v.l - 0.6)); if (score > top) { top = score; best = v } }
    return best
  }
  function generate(seed, dark, tone) {
    const k = seed.c < 0.02 ? 0.25 : tone === "neutral" ? 0.45 : tone === "vivid" ? 1.8 : 1, h = seed.h
    const s = (L, C) => lch(L, C * k, h)
    return dark
      ? [s(0.18, 0.012), s(0.235, 0.016), s(0.315, 0.024), s(0.6, 0.03), s(0.93, 0.01), s(0.79, 0.02), s(0.82, 0.095), lch(0.82, 0.12, 1.2), lch(0.78, 0.13, 0.4)]
      : [s(0.975, 0.008), s(0.935, 0.014), s(0.875, 0.024), s(0.6, 0.03), s(0.24, 0.02), s(0.43, 0.03), s(0.47, 0.12), lch(0.52, 0.12, 1.1), lch(0.5, 0.18, 0.45)]
  }
  ColorQuantizer { id: quant; depth: 4; rescaleSize: 96; source: root.source === "wallpaper" && Walls.still ? "file://" + Walls.still : "" }
  SystemClock { id: clock; precision: SystemClock.Hours }
}
