.pragma library

// Material 3 style colour engine, fresh for Akari. It works in OKLCH with
// CIE L* tones, builds the full set of tonal roles (surface layers, fixed and
// inverse colours, terminal and named colours) and supports the same family
// of dynamic variants as Matugen/Caelestia:
// neutral, tonal spot, vibrant, expressive, fidelity, content, rainbow,
// fruit salad and monochrome.

function clamp(v, lo, hi) { return Math.min(hi, Math.max(lo, v)) }
function tone(v) { return clamp(v, 0, 100) }
function sanitizeDegrees(d) { d %= 360; return d < 0 ? d + 360 : d }

function normalizeHex(hex) {
  let h = String(hex || "").trim().replace(/^#/, "")
  if (h.length === 3) h = h[0] + h[0] + h[1] + h[1] + h[2] + h[2]
  if (h.length === 8) h = h.slice(2)
  if (!/^[0-9a-f]{6}$/i.test(h)) return "808080"
  return h.toLowerCase()
}

function rgbOf(input) {
  if (input && typeof input === "object") {
    if (typeof input.r === "number" && typeof input.g === "number" && typeof input.b === "number") {
      const m = Math.max(input.r, input.g, input.b)
      const k = m <= 1.001 ? 255 : 1
      return { r: clamp(input.r * k, 0, 255), g: clamp(input.g * k, 0, 255), b: clamp(input.b * k, 0, 255) }
    }
    if (typeof input.toString === "function") {
      const s = input.toString()
      if (/^#?[0-9a-f]{3,8}$/i.test(s)) input = s
    }
  }
  const h = normalizeHex(input)
  return { r: parseInt(h.slice(0, 2), 16), g: parseInt(h.slice(2, 4), 16), b: parseInt(h.slice(4, 6), 16) }
}

function byteHex(v) { return Math.round(clamp(v, 0, 255)).toString(16).padStart(2, "0") }
function hex(r, g, b) { return "#" + byteHex(r) + byteHex(g) + byteHex(b) }
function toHex(input) { const c = rgbOf(input); return hex(c.r, c.g, c.b) }

function srgbToLinear(v) { v /= 255; return v <= 0.04045 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4) }
function linearToSrgb(v) {
  v = clamp(v, 0, 1)
  return v <= 0.0031308 ? 12.92 * v : 1.055 * Math.pow(v, 1 / 2.4) - 0.055
}

function linearToOklab(r, g, b) {
  const l = Math.cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b)
  const m = Math.cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b)
  const s = Math.cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b)
  const L = 0.2104542553 * l + 0.793617785 * m - 0.0040720468 * s
  const A = 1.9779984951 * l - 2.428592205 * m + 0.4505937099 * s
  const B = 0.0259040371 * l + 0.7827717662 * m - 0.808675766 * s
  return { l: L, a: A, b: B }
}

function oklabToLinear(L, a, b) {
  const l_ = Math.pow(L + 0.3963377774 * a + 0.2158037573 * b, 3)
  const m_ = Math.pow(L - 0.1055613458 * a - 0.0638541728 * b, 3)
  const s_ = Math.pow(L - 0.0894841775 * a - 1.291485548 * b, 3)
  return {
    r: 4.0767416621 * l_ - 3.3077115913 * m_ + 0.2309699292 * s_,
    g: -1.2684380046 * l_ + 2.6097574011 * m_ - 0.3413193965 * s_,
    b: -0.0041960863 * l_ - 0.7034186147 * m_ + 1.707614701 * s_
  }
}

function toOklch(input) {
  const c = rgbOf(input)
  const rgb = linearToOklab(srgbToLinear(c.r), srgbToLinear(c.g), srgbToLinear(c.b))
  return {
    l: rgb.l,
    c: Math.hypot(rgb.a, rgb.b),
    h: sanitizeDegrees(Math.atan2(rgb.b, rgb.a) * 180 / Math.PI)
  }
}

function inGamut(rgb) {
  const e = 0.0005
  return rgb.r >= -e && rgb.r <= 1 + e && rgb.g >= -e && rgb.g <= 1 + e && rgb.b >= -e && rgb.b <= 1 + e
}

function rawOklch(l, c, hDeg) {
  const rad = hDeg * Math.PI / 180
  return oklabToLinear(l, c * Math.cos(rad), c * Math.sin(rad))
}

function gamutLinear(l, c, hDeg) {
  let rgb = rawOklch(l, c, hDeg)
  if (inGamut(rgb)) return { r: clamp(rgb.r, 0, 1), g: clamp(rgb.g, 0, 1), b: clamp(rgb.b, 0, 1) }
  let lo = 0, hi = c
  for (let i = 0; i < 12; i++) {
    const mid = (lo + hi) / 2
    if (inGamut(rawOklch(l, mid, hDeg))) lo = mid
    else hi = mid
  }
  rgb = rawOklch(l, lo, hDeg)
  return { r: clamp(rgb.r, 0, 1), g: clamp(rgb.g, 0, 1), b: clamp(rgb.b, 0, 1) }
}

function linearToHex(rgb) {
  return hex(linearToSrgb(rgb.r) * 255, linearToSrgb(rgb.g) * 255, linearToSrgb(rgb.b) * 255)
}

function oklchToHex(l, c, hDeg) {
  return linearToHex(gamutLinear(clamp(l, 0, 1), Math.max(0, c), hDeg))
}

function lchToHex(l, c, hRad) { return oklchToHex(l, c, hRad * 180 / Math.PI) }

// A tone is CIE L* (0 black, 100 white), the same target Matugen uses.
// We solve for the OKLab lightness that lands on that tone in sRGB.
function toneColor(toneValue, chroma, hueDeg) {
  const t = tone(toneValue)
  if (t <= 0.01) return "#000000"
  if (t >= 99.99) return "#ffffff"
  const targetY = t <= 8 ? t / 903.3 : Math.pow((t + 16) / 116, 3)
  let lo = 0, hi = 1
  for (let i = 0; i < 11; i++) {
    const mid = (lo + hi) / 2
    const rgb = gamutLinear(mid, chroma, hueDeg)
    const y = 0.2126 * rgb.r + 0.7152 * rgb.g + 0.0722 * rgb.b
    if (y < targetY) lo = mid
    else hi = mid
  }
  return linearToHex(gamutLinear((lo + hi) / 2, chroma, hueDeg))
}

function mixHex(a, b, t) {
  const x = rgbOf(a), y = rgbOf(b)
  return hex(x.r + (y.r - x.r) * t, x.g + (y.g - x.g) * t, x.b + (y.b - x.b) * t)
}

function luminance(input) {
  const c = rgbOf(input)
  return 0.2126 * srgbToLinear(c.r) + 0.7152 * srgbToLinear(c.g) + 0.0722 * srgbToLinear(c.b)
}

function contrast(a, b) {
  const la = luminance(a), lb = luminance(b)
  return (Math.max(la, lb) + 0.05) / (Math.min(la, lb) + 0.05)
}

// Rotate a hue toward the wallpaper seed. Small amounts keep semantic colours
// recognisable (blue stays blue, red stays red) while they belong together.
function harmonizeHue(hue, seedHue, amount) {
  const diff = ((seedHue - hue + 540) % 360) - 180
  return sanitizeDegrees(hue + diff * amount)
}

function rotatedHue(hue, hues, rotations) {
  for (let i = 0; i < hues.length - 1; i++) {
    if (hue >= hues[i] && hue < hues[i + 1]) return sanitizeDegrees(hue + rotations[i])
  }
  return sanitizeDegrees(hue)
}

const EXP_HUES = [0, 21, 51, 121, 151, 191, 271, 321, 360]
const EXP_SECONDARY = [45, 95, 45, 20, 45, 90, 45, 45, 45]
const EXP_TERTIARY = [120, 120, 20, 45, 20, 15, 20, 120, 120]
const VIV_HUES = [0, 41, 61, 101, 131, 181, 251, 301, 360]
const VIV_SECONDARY = [18, 15, 10, 12, 15, 18, 15, 12, 12]
const VIV_TERTIARY = [35, 30, 20, 25, 30, 35, 30, 25, 25]
const HCT_TO_OKLCH = 1 / 285

function variantName(v) {
  const s = String(v || "tonalspot").toLowerCase()
  if (s === "tonal" || s === "tonalspot" || s === "tonal_spot") return "tonalspot"
  if (s === "vivid" || s === "vibrant") return "vibrant"
  if (s === "muted" || s === "neutral") return "neutral"
  if (s === "fruitsalad" || s === "fruit_salad") return "fruitsalad"
  if (["expressive", "fidelity", "content", "rainbow", "monochrome"].includes(s)) return s
  return "tonalspot"
}

function palette(hue, hctChroma, subtract) {
  return { h: sanitizeDegrees(hue), c: Math.max(0, hctChroma - (subtract || 0)) * HCT_TO_OKLCH }
}

function paletteColor(pal, t, mult) {
  return toneColor(t, pal.c * (mult || 1), pal.h)
}

function variantPalettes(hue, sourceHctChroma, variant) {
  const h = sanitizeDegrees(hue)
  const ch = Math.max(0, sourceHctChroma)
  let subtract = 0, mono = false
  let p, s, t, n, nv, e = { h: 25, c: 84 }
  switch (variant) {
    case "neutral":
      subtract = 15
      p = [h, 12]; s = [h, 8]; t = [h, 16]; n = [h, 2]; nv = [h, 2]
      break
    case "vibrant":
      p = [h, 200]
      s = [rotatedHue(h, VIV_HUES, VIV_SECONDARY), 24]
      t = [rotatedHue(h, VIV_HUES, VIV_TERTIARY), 32]
      n = [h, 10]; nv = [h, 12]
      break
    case "expressive":
      p = [sanitizeDegrees(h + 240), 40]
      s = [rotatedHue(h, EXP_HUES, EXP_SECONDARY), 24]
      t = [rotatedHue(h, EXP_HUES, EXP_TERTIARY), 32]
      n = [sanitizeDegrees(h + 15), 8]; nv = [sanitizeDegrees(h + 15), 12]
      break
    case "fidelity":
      p = [h, ch]
      s = [h, Math.max(ch - 32, ch * 0.5)]
      t = [sanitizeDegrees(h + 180), Math.max(24, ch * 0.85)]
      n = [h, ch / 8 + 4]; nv = [h, ch / 8 + 8]
      break
    case "content":
      p = [h, ch]
      s = [h, Math.max(ch - 32, ch * 0.5)]
      t = [sanitizeDegrees(h + 60), Math.max(32, ch)]
      n = [h, ch / 8 + 4]; nv = [h, ch / 8 + 8]
      break
    case "rainbow":
      p = [h, 48]; s = [h, 16]; t = [sanitizeDegrees(h + 60), 24]; n = [h, 0]; nv = [h, 0]
      break
    case "fruitsalad":
      p = [sanitizeDegrees(h - 50), 48]
      s = [sanitizeDegrees(h - 50), 36]
      t = [h, 36]; n = [h, 10]; nv = [h, 16]
      break
    case "monochrome":
      mono = true
      p = [h, 0]; s = [h, 0]; t = [h, 0]; n = [h, 0]; nv = [h, 0]; e = { h: 25, c: 0 }
      break
    default: // tonal spot
      p = [h, 36]; s = [h, 16]; t = [sanitizeDegrees(h + 60), 24]; n = [h, 6]; nv = [h, 8]
  }
  // Caelestia's neutral style takes an extra 15 HCT chroma away from everything.
  return {
    primary: palette(p[0], p[1], subtract),
    secondary: palette(s[0], s[1], subtract),
    tertiary: palette(t[0], t[1], subtract),
    neutral: palette(n[0], n[1], subtract),
    neutralVariant: palette(nv[0], nv[1], subtract),
    error: palette(e.h, e.c, subtract),
    monochrome: mono,
    variant: variant,
    sourceHue: h
  }
}

function surfaceMultipliers(v) {
  const table = {
    neutral: [2.5, 1.3, 1.6, 1.9, 2.2],
    tonalspot: [1.7, 1.25, 1.4, 1.5, 1.7],
    expressive: [1.75, 1.15, 1.3, 1.45, 1.6],
    vibrant: [1.36, 1.08, 1.15, 1.22, 1.29]
  }
  return table[v] || [1, 1, 1, 1, 1]
}

function isYellow(h) { return h >= 72 && h <= 108 }

function generateScheme(sourceColor, dark, variantInput) {
  const variant = variantName(variantInput)
  const source = toOklch(sourceColor)
  const sourceHctChroma = source.c / HCT_TO_OKLCH
  const pal = variantPalettes(source.h, sourceHctChroma, variant)
  const P = pal.primary, S = pal.secondary, T = pal.tertiary, N = pal.neutral, NV = pal.neutralVariant, E = pal.error
  const mono = pal.monochrome
  const hue = pal.sourceHue
  const yellow = isYellow(N.h)
  const mult = surfaceMultipliers(variant)
  const c = {}
  const darkTone = dark ? 1 : 0

  function pc(p, t, m) { return paletteColor(p, t, m || 1) }

  // Surfaces follow Material's 2025 tones, so dark cards are deep and layered.
  const surfTone = dark ? 4 : (yellow ? 99 : variant === "vibrant" ? 97 : 98)
  const dimTone = dark ? 4 : (yellow ? 90 : variant === "vibrant" ? 85 : 87)
  const brightTone = dark ? 18 : (yellow ? 99 : variant === "vibrant" ? 97 : 98)
  const lowestTone = dark ? 0 : 100
  const lowTone = dark ? 6 : (yellow ? 98 : variant === "vibrant" ? 95 : 96)
  const containerTone = dark ? 9 : (yellow ? 96 : variant === "vibrant" ? 92 : 94)
  const highTone = dark ? 12 : (yellow ? 94 : variant === "vibrant" ? 90 : 92)
  const highestTone = dark ? 15 : (yellow ? 92 : variant === "vibrant" ? 88 : 90)

  c.surface = pc(N, surfTone)
  c.background = c.surface
  c.surfaceDim = dark ? c.surface : pc(N, dimTone, mult[0])
  c.surfaceBright = dark ? pc(N, brightTone, mult[0]) : c.surface
  c.surfaceContainerLowest = pc(N, lowestTone)
  c.surfaceContainerLow = pc(N, lowTone, mult[1])
  c.surfaceContainer = pc(N, containerTone, mult[2])
  c.surfaceContainerHigh = pc(N, highTone, mult[3])
  c.surfaceContainerHighest = pc(N, highestTone, mult[4])
  c.onSurface = pc(N, dark ? 90 : 10)
  c.onBackground = c.onSurface
  c.onSurfaceVariant = pc(NV, dark ? 80 : 30)
  c.outline = pc(NV, dark ? 60 : 50)
  c.outlineVariant = pc(NV, dark ? 30 : 80)
  c.inverseSurface = pc(N, dark ? 90 : 20)
  c.inverseOnSurface = pc(N, dark ? 20 : 95)

  // Primary, secondary and tertiary families.
  function family(paletteObj, name, inverse) {
    c[name] = pc(paletteObj, dark ? 80 : 40)
    c["on" + name[0].toUpperCase() + name.slice(1)] = pc(paletteObj, dark ? 20 : 100)
    c[name + "Container"] = pc(paletteObj, dark ? 30 : 90)
    c["on" + name[0].toUpperCase() + name.slice(1) + "Container"] = pc(paletteObj, dark ? 90 : 10)
    c[name + "Fixed"] = pc(paletteObj, 90)
    c[name + "FixedDim"] = pc(paletteObj, 80)
    c["on" + name[0].toUpperCase() + name.slice(1) + "Fixed"] = pc(paletteObj, 10)
    c["on" + name[0].toUpperCase() + name.slice(1) + "FixedVariant"] = pc(paletteObj, 30)
    if (inverse) c.inversePrimary = pc(paletteObj, dark ? 40 : 80)
  }
  family(P, "primary", true)
  family(S, "secondary", false)
  family(T, "tertiary", false)
  family(E, "error", false)

  // Extended semantic families.
  const successHue = mono ? hue : harmonizeHue(145, hue, 0.28)
  const successPal = palette(successHue, mono ? 0 : 42, 0)
  family(successPal, "success", false)
  const warningPal = palette(mono ? hue : 70, mono ? 0 : 64, 0)
  family(warningPal, "warning", false)

  // Palette key colours.
  c.primaryPaletteKeyColour = pc(P, 50)
  c.secondaryPaletteKeyColour = pc(S, 50)
  c.tertiaryPaletteKeyColour = pc(T, 50)
  c.neutralPaletteKeyColour = pc(N, 50)
  c.neutralVariantPaletteKeyColour = pc(NV, 50)
  c.errorPaletteKeyColour = pc(E, 50)

  c.scrim = "#000000"
  c.shadow = "#000000"
  c.surfaceTint = c.primary

  // Terminal colours: familiar ANSI hues, gently pulled toward the wallpaper.
  const ansiBase = [
    [null, 0, 0], [25, 0.145, 0], [145, 0.135, 0], [85, 0.135, 0],
    [265, 0.145, 0], [330, 0.135, 0], [195, 0.125, 0], [null, 0, 0],
    [null, 0, 0], [25, 0.145, 0], [145, 0.135, 0], [85, 0.135, 0],
    [265, 0.145, 0], [330, 0.135, 0], [195, 0.125, 0], [null, 0, 0]
  ]
  const ansiTonesDark = [20, 72, 74, 76, 70, 72, 72, 86, 45, 84, 86, 88, 82, 84, 84, 97]
  const ansiTonesLight = [25, 45, 48, 42, 46, 44, 46, 34, 55, 38, 42, 36, 40, 38, 40, 100]
  for (let i = 0; i < 16; i++) {
    const entry = ansiBase[i]
    if (entry[0] === null) {
      const neutralTone = dark ? ansiTonesDark[i] : ansiTonesLight[i]
      c["term" + i] = pc(N, neutralTone)
    } else {
      let h = entry[0]
      if (!mono) h = harmonizeHue(h, hue, variant === "neutral" ? 0.1 : 0.3)
      let chroma = mono ? 0 : entry[1]
      let t = dark ? ansiTonesDark[i] : ansiTonesLight[i]
      // The bright half is a touch lighter in dark mode and deeper in light mode.
      if (dark && i >= 9 && i <= 14) chroma *= 1.08
      if (!dark && i >= 9 && i <= 14) {
        t -= 6
        chroma *= 1.05
      }
      c["term" + i] = mono ? pc(N, t) : toneColor(t, chroma, h)
    }
  }

  // Named Catppuccin-style roles, harmonised toward the seed like Caelestia.
  const named = [
    ["rosewater", 20, 0.065], ["flamingo", 5, 0.075], ["pink", 330, 0.095], ["mauve", 290, 0.11],
    ["red", 25, 0.135], ["maroon", 10, 0.11], ["peach", 45, 0.12], ["yellow", 80, 0.12],
    ["green", 140, 0.12], ["teal", 170, 0.11], ["sky", 205, 0.105], ["sapphire", 230, 0.12],
    ["blue", 265, 0.135], ["lavender", 285, 0.11]
  ]
  for (const [name, baseHue, baseChroma] of named) {
    if (mono) {
      c[name] = pc(N, dark ? 82 : 48)
      continue
    }
    const h = harmonizeHue(baseHue, hue, variant === "neutral" ? 0.15 : 0.42)
    const chroma = baseChroma * (variant === "neutral" ? 0.35 : 1)
    c[name] = toneColor(dark ? 82 : 48, chroma, h)
  }

  // KDE link / state colours.
  const kdeBase = [
    ["klink", 250, 0.14], ["kvisited", 280, 0.13], ["knegative", 10, 0.15],
    ["kneutral", 35, 0.13], ["kpositive", 145, 0.13]
  ]
  for (const [name, baseHue, baseChroma] of kdeBase) {
    if (mono) {
      c[name] = pc(N, dark ? 82 : 46)
      c[name + "Selection"] = pc(N, dark ? 90 : 35)
      continue
    }
    const h = harmonizeHue(baseHue, hue, 0.22)
    c[name] = toneColor(dark ? 74 : 46, baseChroma, h)
    c[name + "Selection"] = toneColor(dark ? 85 : 36, baseChroma * 0.9, h)
  }

  return c
}

// Backwards-friendly 9-colour preview list.
function previewPalette(scheme) {
  return [
    scheme.surface, scheme.surfaceContainer, scheme.surfaceContainerHighest,
    scheme.outline, scheme.onSurface, scheme.onSurfaceVariant,
    scheme.primary, scheme.warning, scheme.error
  ]
}
