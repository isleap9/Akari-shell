.pragma library

// Material 3 colour schemes, the way Caelestia and Matugen make them: real HCT (CAM16 hue and chroma, L* tone), the 2025
// recipe for neutral, tonal spot, vibrant and expressive, and the 2021 one for the styles 2025 doesn't cover. Written after
// Google's material-color-utilities (Apache-2.0), for a phone at normal contrast. Colours are 0xRRGGBB numbers in here.
//   scheme(seed, dark, style)  every role as "#rrggbb"
//   analyse(colours)           a picture's best seed, and the light and style that suit it

// ---- numbers and plain colours ----
function clamp(v, lo, hi) { return v < lo ? lo : v > hi ? hi : v }
function turn(d) { d %= 360; return d < 0 ? d + 360 : d }
function apart(a, b) { return 180 - Math.abs(Math.abs(a - b) - 180) }
function hex(n) { return "#" + (n + 0x1000000).toString(16).slice(1) }
function number(c) {
  if (typeof c === "number") return c
  const s = String(c).replace("#", "")
  return parseInt(s.length === 8 ? s.slice(2) : s, 16) || 0      // Qt writes a see-through colour as #aarrggbb
}
function linear(v) { v /= 255; return 100 * (v <= 0.040449936 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4)) }
function gammaOf(v) { v /= 100; return 255 * (v <= 0.0031308 ? v * 12.92 : 1.055 * Math.pow(v, 1 / 2.4) - 0.055) }
function pack(r, g, b) { return clamp(Math.round(gammaOf(r)), 0, 255) << 16 | clamp(Math.round(gammaOf(g)), 0, 255) << 8 | clamp(Math.round(gammaOf(b)), 0, 255) }
const LIN = Array.from({ length: 256 }, (_, i) => linear(i))
const EDGES = Array.from({ length: 255 }, (_, i) => linear(i + 0.5))      // where one 8 bit value ends and the next begins
const E = 216 / 24389, K = 24389 / 27
function labF(t) { return t > E ? Math.cbrt(t) : (K * t + 16) / 116 }
function yOf(tone) { const f = (tone + 16) / 116, c = f * f * f; return 100 * (c > E ? c : (116 * f - 16) / K) }
function toneOfY(y) { return 116 * labF(y / 100) - 16 }
function toneOf(n) { return toneOfY(0.2126 * LIN[n >> 16] + 0.7152 * LIN[n >> 8 & 255] + 0.0722 * LIN[n & 255]) }
function lab(n) {
  const r = LIN[n >> 16], g = LIN[n >> 8 & 255], b = LIN[n & 255]
  const x = labF((0.41233895 * r + 0.35762064 * g + 0.18051042 * b) / 95.047), y = labF((0.2126 * r + 0.7152 * g + 0.0722 * b) / 100)
  const z = labF((0.01932141 * r + 0.11916382 * g + 0.95034478 * b) / 108.883)
  return [116 * y - 16, 500 * (x - y), 200 * (y - z)]
}
function mixHex(a, b, t) {
  const x = number(a), y = number(b), m = (s) => Math.round((x >> s & 255) + ((y >> s & 255) - (x >> s & 255)) * t)
  return hex(m(16) << 16 | m(8) << 8 | m(0))
}

// ---- HCT ----
// CAM16 as seen on a mid grey background in ordinary light.
const VIEW = (function () {
  const la = 200 / Math.PI * yOf(50) / 100, c = 0.69, white = [95.047, 100, 108.883]
  const cone = [white[0] * 0.401288 + white[1] * 0.650173 - white[2] * 0.051461, -white[0] * 0.250268 + white[1] * 1.204414 + white[2] * 0.045854, -white[0] * 0.002079 + white[1] * 0.048952 + white[2] * 0.953127]
  const d = clamp(1 - Math.exp((-la - 42) / 92) / 3.6, 0, 1), k = 1 / (5 * la + 1), k4 = k * k * k * k
  const fl = k4 * la + 0.1 * (1 - k4) * (1 - k4) * Math.cbrt(5 * la), n = yOf(50) / 100, nbb = 0.725 / Math.pow(n, 0.2)
  const gain = cone.map((w) => d * 100 / w + 1 - d)
  const seen = cone.map((w, i) => { const f = Math.pow(fl * gain[i] * w / 100, 0.42); return 400 * f / (f + 27.13) })
  return { gain: gain, fl: fl, nbb: nbb, aw: (2 * seen[0] + seen[1] + 0.05 * seen[2]) * nbb, cz: c * (1.48 + Math.sqrt(n)), p1: 50000 / 13 * nbb, room: Math.pow(1.64 - Math.pow(0.29, n), 0.73) }
})()
function adapt(v) { const f = Math.pow(Math.abs(v), 0.42); return (v < 0 ? -400 : 400) * f / (f + 27.13) }
function unadapt(v) { const a = Math.abs(v), f = Math.pow(Math.max(0, 27.13 * a / (400 - a)), 1 / 0.42); return v < 0 ? -f : f }
function eccentric(rad) { return 0.25 * (Math.cos(rad + 2) + 3.8) }

function hct(n) {
  const r = LIN[n >> 16], g = LIN[n >> 8 & 255], b = LIN[n & 255]
  const x = 0.41233895 * r + 0.35762064 * g + 0.18051042 * b, y = 0.2126 * r + 0.7152 * g + 0.0722 * b, z = 0.01932141 * r + 0.11916382 * g + 0.95034478 * b
  const k = VIEW.fl / 100
  const R = adapt(k * VIEW.gain[0] * (0.401288 * x + 0.650173 * y - 0.051461 * z)), G = adapt(k * VIEW.gain[1] * (-0.250268 * x + 1.204414 * y + 0.045854 * z)), B = adapt(k * VIEW.gain[2] * (-0.002079 * x + 0.048952 * y + 0.953127 * z))
  const p = (11 * R - 12 * G + B) / 11, q = (R + G - 2 * B) / 9, h = turn(Math.atan2(q, p) * 180 / Math.PI)
  const j = Math.pow((40 * R + 20 * G + B) / 20 * VIEW.nbb / VIEW.aw, VIEW.cz)      // lightness, 0 to 1
  const t = VIEW.p1 * eccentric((h < 20.14 ? h + 360 : h) * Math.PI / 180) * Math.sqrt(p * p + q * q) / ((20 * R + 20 * G + 21 * B) / 20 + 0.305)
  return { n: n, h: h, c: Math.pow(t, 0.9) * VIEW.room * Math.sqrt(j), t: toneOfY(y) }
}

function hueOf(v) {
  const R = adapt(0.001200833568784504 * v[0] + 0.002389694492170889 * v[1] + 0.0002795742885861124 * v[2])
  const G = adapt(0.0005891086651375999 * v[0] + 0.0029785502573438758 * v[1] + 0.0003270666104008398 * v[2])
  const B = adapt(0.00010146692491640572 * v[0] + 0.0005364214359186694 * v[1] + 0.0032979401770712076 * v[2])
  return Math.atan2((R + G - 2 * B) / 9, (11 * R - 12 * G + B) / 11)
}
function ordered(a, b, c) { const full = Math.PI * 2; return (b - a + full * 4) % full < (c - a + full * 4) % full }

// The colour with this hue, chroma and tone, or the most colourful one there is when that chroma doesn't exist.
function solve(h, c, t) {
  if (c < 0.0001 || t < 0.0001 || t > 99.9999) { const y = yOf(t); return pack(y, y, y) }
  const rad = turn(h) / 180 * Math.PI, y = yOf(t)
  const cos = Math.cos(rad), sin = Math.sin(rad), p1 = VIEW.p1 * eccentric(rad)
  let j = Math.sqrt(y) * 11
  for (let i = 0; i < 5; i++) {
    const u = Math.pow(c / Math.sqrt(j / 100) / VIEW.room, 1 / 0.9), p2 = VIEW.aw * Math.pow(j / 100, 1 / VIEW.cz) / VIEW.nbb
    const m = 23 * (p2 + 0.305) * u / (23 * p1 + 11 * u * cos + 108 * u * sin), a = m * cos, b = m * sin
    const R = unadapt((460 * p2 + 451 * a + 288 * b) / 1403), G = unadapt((460 * p2 - 891 * a - 261 * b) / 1403), B = unadapt((460 * p2 - 220 * a - 6300 * b) / 1403)
    const r = 1373.2198709594231 * R - 1100.4251190754821 * G - 7.278681089101213 * B
    const g = -271.815969077903 * R + 559.6580465940733 * G - 32.46047482791194 * B
    const l = 1.9622899599665666 * R - 57.173814538844006 * G + 308.7233197812385 * B
    if (r < 0 || g < 0 || l < 0) break
    const got = 0.2126 * r + 0.7152 * g + 0.0722 * l
    if (got <= 0) break
    if (i === 4 || Math.abs(got - y) < 0.002) { if (r > 100.01 || g > 100.01 || l > 100.01) break; return pack(r, g, l) }
    j -= (got - y) * j / (2 * got)
  }
  return edge(y, rad)
}
// Out of reach: walk the outline of the RGB cube at this brightness to where the hue is right.
function edge(y, rad) {
  let left = null, right = null, lh = 0, rh = 0, whole = true
  const W = [0.2126, 0.7152, 0.0722]
  for (let axis = 0; axis < 3; axis++) for (let k = 0; k < 4; k++) {
    const p = (axis + 1) % 3, q = (axis + 2) % 3, v = [0, 0, 0]
    // The two other channels are at an end of the cube each, in the order Google visits them.
    const first = k <= 1 ? 0 : 100, second = k % 2 ? 100 : 0
    if (axis === 1) { v[q] = second; v[p] = first } else { v[Math.min(p, q)] = first; v[Math.max(p, q)] = second }
    v[axis] = (y - v[p] * W[p] - v[q] * W[q]) / W[axis]
    if (v[axis] < 0 || v[axis] > 100) continue
    const h = hueOf(v)
    if (!left) { left = right = v; lh = rh = h; continue }
    if (whole || ordered(lh, h, rh)) { whole = false; if (ordered(lh, rad, h)) { right = v; rh = h } else { left = v; lh = h } }
  }
  for (let axis = 0; axis < 3; axis++) {
    if (left[axis] === right[axis]) continue
    const up = left[axis] < right[axis], below = (x) => Math.floor(gammaOf(x) - 0.5), above = (x) => Math.ceil(gammaOf(x) - 0.5)
    let lp = up ? below(left[axis]) : above(left[axis]), rp = up ? above(right[axis]) : below(right[axis])
    for (let i = 0; i < 8 && Math.abs(rp - lp) > 1; i++) {
      const mp = Math.floor((lp + rp) / 2), f = (EDGES[mp] - left[axis]) / (right[axis] - left[axis])
      const mid = [left[0] + (right[0] - left[0]) * f, left[1] + (right[1] - left[1]) * f, left[2] + (right[2] - left[2]) * f], h = hueOf(mid)
      if (ordered(lh, rad, h)) { right = mid; rp = mp } else { left = mid; lh = h; lp = mp }
    }
  }
  return pack((left[0] + right[0]) / 2, (left[1] + right[1]) / 2, (left[2] + right[2]) / 2)
}
function from(h, c, t) { return hct(solve(h, c, t)) }
function yellow(h) { return h >= 105 && h < 125 }
function cyan(h) { return h >= 170 && h < 207 }
function blue(h) { return h >= 250 && h < 270 }

// ---- contrast ----
function ratio(a, b) { const x = yOf(clamp(a, 0, 100)), y = yOf(clamp(b, 0, 100)); return (Math.max(x, y) + 5) / (Math.min(x, y) + 5) }
function lighter(t, want) {
  const y = yOf(t), up = want * (y + 5) - 5, real = (Math.max(up, y) + 5) / (Math.min(up, y) + 5), out = toneOfY(up) + 0.4
  return real < want && want - real > 0.04 || out < 0 || out > 100 ? -1 : out
}
function darker(t, want) {
  const y = yOf(t), down = (y + 5) / want - 5, real = (Math.max(down, y) + 5) / (Math.min(down, y) + 5), out = toneOfY(down) - 0.4
  return real < want && want - real > 0.04 || out < 0 || out > 100 ? -1 : out
}
// A tone you can read on this one.
function readable(bg, want) {
  let up = lighter(bg, want), down = darker(bg, want)
  if (up < 0) up = 100
  if (down < 0) down = 0
  const a = ratio(up, bg), b = ratio(down, bg)
  if (Math.round(bg) < 60) return a >= want || a >= b || Math.abs(a - b) < 0.1 && a < want && b < want ? up : down
  return b >= want || b >= a ? down : up
}

// ---- palettes: one hue and chroma in every tone ----
function shade(p, t, times) {
  const c = p.c * (times || 1)
  if (t !== 99 || !yellow(p.h)) return solve(p.h, c, t)
  const a = solve(p.h, c, 98), b = 0xffffff, m = (s) => Math.round(((a >> s & 255) + (b >> s & 255)) / 2)
  return m(16) << 16 | m(8) << 8 | m(0)
}
// The tone nearest the middle where a palette reaches its full chroma.
function keyTone(p) {
  if (p.key !== undefined) return p.key
  const most = {}, max = (t) => most[t] ?? (most[t] = from(p.h, 200, t).c)
  let lo = 0, hi = 100
  while (lo < hi) {
    const mid = Math.floor((lo + hi) / 2)
    if (max(mid) >= p.c - 0.01) {
      if (Math.abs(lo - 50) < Math.abs(hi - 50)) hi = mid
      else if (lo === mid) break
      else lo = mid
    } else if (max(mid) < max(mid + 1)) lo = mid + 1
    else hi = mid
  }
  return from(p.h, p.c, lo).t
}
function step(h, stops, by) { for (let i = 0; i < by.length && i < stops.length - 1; i++) if (h >= stops[i] && h < stops[i + 1]) return by[i]; return null }
function shift(h, stops, by) { return turn(h + (step(h, stops, by) ?? 0)) }
function pal(h, c) { return { h: h, c: c } }

// How warm or cool hues look, for the third colour of Content and Fidelity.
function warmth(n) {
  const l = lab(n), h = turn(Math.atan2(l[2], l[1]) * 180 / Math.PI)
  return -0.5 + 0.02 * Math.pow(Math.sqrt(l[1] * l[1] + l[2] * l[2]), 1.07) * Math.cos(turn(h - 50) * Math.PI / 180)
}
function liked(x) { const h = Math.round(x.h); return h >= 90 && h <= 111 && Math.round(x.c) > 16 && Math.round(x.t) < 65 ? from(x.h, x.c, 70) : x }      // no murky yellow-greens
function partner(s, opposite) {
  const wheel = [], heat = []
  for (let h = 0; h <= 360; h++) { wheel.push(solve(h, s.c, s.t)); heat.push(warmth(wheel[h])) }
  const own = warmth(s.n)
  let cold = 0, warm = 0
  for (let h = 1; h <= 360; h++) { if (heat[h] < heat[cold]) cold = h; if (heat[h] >= heat[warm]) warm = h }
  const lo = Math.min(heat[cold], own), range = Math.max(heat[warm], own) - lo, rel = (v) => range === 0 ? 0.5 : (v - lo) / range
  const start = Math.round(s.h)
  if (opposite) {
    const ch = own < heat[cold] ? s.h : hct(wheel[cold]).h, wh = own >= heat[warm] ? s.h : hct(wheel[warm]).h
    const between = (a, x, y) => x < y ? x <= a && a <= y : x <= a || a <= y
    const flip = between(s.h, ch, wh), a = flip ? wh : ch, b = flip ? ch : wh
    let best = wheel[start], err = 1000
    for (let i = 0; i <= 360; i++) {
      const h = turn(a + i)
      if (!between(h, a, b)) continue
      const off = Math.abs(1 - rel(own) - rel(heat[Math.round(h)]))
      if (off < err) { err = off; best = wheel[Math.round(h)] }
    }
    return liked(hct(best))
  }
  // The next of six colours that are equally far apart in warmth.
  let last = rel(heat[start]), total = 0
  for (let i = 0; i < 360; i++) { const v = rel(heat[(start + i) % 360]); total += Math.abs(v - last); last = v }
  let sum = 0, h = start
  last = rel(heat[start])
  for (let i = 1; i <= 360; i++) {
    h = (start + i) % 360
    const v = rel(heat[h])
    sum += Math.abs(v - last); last = v
    if (sum >= total / 6) break
  }
  return liked(hct(wheel[h]))
}

function palettes(s, dark, style) {
  const h = s.h, c = s.c, out = { e: pal(25, 84) }
  function put(p, q, t, n, v) { out.p = p; out.s = q; out.t = t; out.n = n; out.v = v }
  const bad = () => step(h, [0, 3, 13, 23, 33, 43, 153, 273, 360], [12, 22, 32, 12, 22, 32, 22, 12]) ?? h
  switch (style) {
    case "content":
    case "fidelity": {
      const t = partner(s, style === "fidelity")
      put(pal(h, c), pal(h, Math.max(c - 32, c / 2)), { h: t.h, c: t.c, key: t.t }, pal(h, c / 8), pal(h, c / 8 + 4))
      break
    }
    case "fruitsalad": put(pal(turn(h - 50), 48), pal(turn(h - 50), 36), pal(h, 36), pal(h, 10), pal(h, 16)); break
    case "rainbow": put(pal(h, 48), pal(h, 16), pal(turn(h + 60), 24), pal(h, 0), pal(h, 0)); break
    case "monochrome": put(pal(h, 0), pal(h, 0), pal(h, 0), pal(h, 0), pal(h, 0)); break
    case "neutral":
      put(pal(h, blue(h) ? 12 : 8), pal(h, blue(h) ? 6 : 4), pal(shift(h, [0, 38, 105, 161, 204, 278, 333, 360], [-32, 26, 10, -39, 24, -15, -32]), 20), pal(h, 1.4), pal(h, 1.4 * 2.2))
      out.e = pal(bad(), 50)
      break
    case "vibrant": {
      const by = [0, 38, 105, 140, 333, 360], to = [-14, 10, -14, 10, -14], n = shift(h, by, to)
      put(pal(h, 74), pal(n, 56), pal(shift(h, [0, 38, 71, 105, 140, 161, 253, 333, 360], [-72, 35, 24, -24, 62, 50, 62, -72]), 56), pal(n, 28), pal(n, 28 * 1.29))
      out.e = pal(bad(), 80)
      break
    }
    case "expressive": {
      const by = [0, 105, 140, 204, 253, 278, 300, 333, 360], n = shift(h, [0, 71, 124, 253, 278, 300, 360], [10, 0, 10, 0, 10, 0]), nc = dark ? yellow(n) ? 6 : 14 : 18
      put(pal(h, dark ? 36 : 48), pal(shift(h, by, [-160, 155, -100, 96, -96, -156, -165, -160]), dark ? 16 : 24), pal(shift(h, by, [-165, 160, -105, 101, -101, -160, -170, -165]), 48), pal(n, nc), pal(n, nc * (yellow(n) ? 1.6 : 2.3)))
      out.e = pal(bad(), 64)
      break
    }
    default:
      put(pal(h, dark ? 26 : 32), pal(h, 16), pal(shift(h, [0, 20, 71, 161, 333, 360], [-40, 48, -32, 40, -32]), 28), pal(h, 5), pal(h, 8.5))
      out.e = pal(bad(), 60)
  }
  return out
}

// ---- which tone each role gets ----
const FAMILIES = [["primary", "p"], ["secondary", "s"], ["tertiary", "t"], ["error", "e"]]
function cap(s) { return s[0].toUpperCase() + s.slice(1) }

// The tone where a palette is most colourful, looking down from white or up from black.
function fullest(p, down, times) {
  const c = p.c * (times || 1)
  let t = down ? 100 : 0, best = from(p.h, c, t).c, out = t
  while (best < c && t >= 0 && t <= 100) { t += down ? -1 : 1; const got = from(p.h, c, t).c; if (got > best) { best = got; out = t } }
  return out
}
function high(p, lo, hi, times) { return clamp(fullest(p, true, times), lo ?? 0, hi ?? 100) }
function low(p, lo, hi) { return clamp(fullest(p, false), lo ?? 0, hi ?? 100) }

function roles2025(P, dark, style) {
  const n = P.n, y = yellow(n.h), vib = style === "vibrant", exp = style === "expressive", neu = style === "neutral", out = {}
  const more = (a, b, c, cy, d) => neu ? a : style === "tonalspot" ? b : exp ? (y ? cy : c) : d      // extra chroma, for each style
  function put(name, p, t, times) { out[name] = shade(P[p], t, times) }
  const light = (a, b, c) => y ? a : vib ? b : c
  const dim = dark ? 4 : light(90, 85, 87), bright = dark ? 18 : light(99, 97, 98), top = dark ? bright : dim
  put("surface", "n", dark ? 4 : bright)
  put("surfaceDim", "n", dim, dark ? 1 : more(2.5, 1.7, 1.75, 2.7, 1.36))
  put("surfaceBright", "n", bright, dark ? more(2.5, 1.7, 1.75, 2.7, 1.36) : 1)
  put("surfaceContainerLowest", "n", dark ? 0 : 100)
  put("surfaceContainerLow", "n", dark ? 6 : light(98, 95, 96), more(1.3, 1.25, 1.15, 1.3, 1.08))
  put("surfaceContainer", "n", dark ? 9 : light(96, 92, 94), more(1.6, 1.4, 1.3, 1.6, 1.15))
  put("surfaceContainerHigh", "n", dark ? 12 : light(94, 90, 92), more(1.9, 1.5, 1.45, 1.95, 1.22))
  put("surfaceContainerHighest", "n", dark ? 15 : light(92, 88, 90), more(2.2, 1.7, 1.6, 2.3, 1.29))
  const on = (bg, want, t) => ratio(bg, t ?? bg) >= want ? t ?? bg : readable(bg, want), ink = more(2.2, 1.7, 1.6, dark ? 3 : 2.3, 1)
  put("onSurface", "n", on(top, dark ? 11 : 9, vib ? high(n, 0, 100, 1.1) : top), ink)
  put("onSurfaceVariant", "n", on(top, dark ? 6 : 4.5), ink)
  put("outline", "n", on(top, 3), ink)
  put("outlineVariant", "n", on(top, 1.5), ink)
  const inv = dark ? 98 : 4
  put("inverseSurface", "n", inv)
  put("inverseOnSurface", "n", on(inv, 7))

  const p = P.p, s = P.s, t = P.t, e = P.e
  const main = {
    primary: neu ? (dark ? 80 : 40) : !vib && !exp ? (dark ? 80 : high(p)) : high(p, 0, exp && !dark ? (yellow(p.h) ? 25 : 98) : cyan(p.h) ? 88 : 98),
    secondary: neu ? (dark ? low(s, 0, 98) : high(s)) : vib ? high(s, 0, dark ? 90 : 98) : dark ? 80 : high(s),
    tertiary: vib || exp ? high(t, 0, cyan(t.h) ? 88 : dark ? 98 : 100) : high(t, 0, dark ? 98 : 100),
    error: dark ? low(e, 0, 98) : high(e)
  }
  const box = (d) => ({
    primary: neu ? (d ? 30 : 90) : vib ? (d ? low(p, 66, 93) : high(p, 66, cyan(p.h) ? 88 : 93)) : exp ? (d ? low(p, 30, 93) : high(p, 78, cyan(p.h) ? 88 : 90)) : d ? low(p, 35, 93) : high(p, 0, 90),
    secondary: vib ? (d ? low(s, 30, 40) : high(s, 84, 90)) : exp ? (d ? 15 : high(s, 90, 95)) : d ? 25 : 90,
    tertiary: neu ? high(t, 0, d ? 93 : 96) : vib ? (d ? high(t, 0, 93) : high(t, 72, 100)) : exp ? high(t, 75, cyan(t.h) ? 88 : d ? 93 : 100) : high(t, 0, d ? 93 : 100),
    error: d ? low(e, 30, 93) : high(e, 0, 90)
  })
  const own = box(dark), fixed = box(false)
  for (const [name, k] of FAMILIES) {
    // At least five tones from its container, readable on every surface, and never a middling tone nothing reads on.
    let m = dark ? clamp(main[name], own[name] + 5, 100) : clamp(main[name], 0, own[name] - 5)
    m = on(top, 4.5, m)
    m = m >= 57 ? clamp(m, 65, 100) : clamp(m, 0, 49)
    put(name, k, m)
    put("on" + cap(name), k, on(m, 6))
    put(name + "Container", k, own[name])
    put("on" + cap(name) + "Container", k, on(own[name], name === "error" ? 4.5 : 6))
    if (name === "error") continue
    const dimmer = clamp(fixed[name] - 5, 0, 100)
    put(name + "Fixed", k, fixed[name])
    put(name + "FixedDim", k, dimmer)
    put("on" + cap(name) + "Fixed", k, on(dimmer, 7))
    put("on" + cap(name) + "FixedVariant", k, on(dimmer, 4.5))
  }
  put("inversePrimary", "p", on(inv, 6, high(p)))
  return out
}

function roles2021(P, dark, style, s) {
  const mono = style === "monochrome", faithful = style === "content" || style === "fidelity", out = {}
  function put(name, p, t) { out[name] = shade(P[p], t) }
  const top = dark ? 24 : 87, on = (bg, want, t) => ratio(bg, t) >= want ? t : readable(bg, want)
  put("surface", "n", dark ? 6 : 98)
  put("surfaceDim", "n", dark ? 6 : 87)
  put("surfaceBright", "n", dark ? 24 : 98)
  put("surfaceContainerLowest", "n", dark ? 4 : 100)
  put("surfaceContainerLow", "n", dark ? 10 : 96)
  put("surfaceContainer", "n", dark ? 12 : 94)
  put("surfaceContainerHigh", "n", dark ? 17 : 92)
  put("surfaceContainerHighest", "n", dark ? 22 : 90)
  put("onSurface", "n", on(top, 7, dark ? 90 : 10))
  put("onSurfaceVariant", "v", on(top, 4.5, dark ? 80 : 30))
  put("outline", "v", on(top, 3, dark ? 60 : 50))
  put("outlineVariant", "v", dark ? 30 : 80)
  const inv = dark ? 90 : 20
  put("inverseSurface", "n", inv)
  put("inverseOnSurface", "n", on(inv, 7, dark ? 20 : 95))

  // From a starting tone to where the palette has the chroma it asks for.
  function reach(p, t, down) {
    let near = from(p.h, p.c, t).c, peak = near
    while (near < p.c) {
      t += down ? -1 : 1
      const c = from(p.h, p.c, t).c
      if (peak > c || Math.abs(c - p.c) < 0.4) break
      if (Math.abs(c - p.c) < Math.abs(near - p.c)) near = c
      peak = Math.max(peak, c)
    }
    return t
  }
  const main = { primary: mono ? (dark ? 100 : 0) : dark ? 80 : 40, secondary: dark ? 80 : 40, tertiary: mono ? (dark ? 90 : 25) : dark ? 80 : 40, error: dark ? 80 : 40 }
  const box = {
    primary: faithful ? s.t : mono ? (dark ? 85 : 25) : dark ? 30 : 90,
    secondary: mono ? (dark ? 30 : 85) : faithful ? reach(P.s, dark ? 30 : 90, !dark) : dark ? 30 : 90,
    tertiary: mono ? (dark ? 60 : 49) : faithful ? liked(hct(shade(P.t, s.t))).t : dark ? 30 : 90,
    error: dark ? 30 : 90
  }
  const text = { primary: mono ? (dark ? 10 : 90) : dark ? 20 : 100, secondary: mono && dark ? 10 : dark ? 20 : 100, tertiary: mono ? (dark ? 10 : 90) : dark ? 20 : 100, error: dark ? 20 : 100 }
  const boxed = { primary: mono ? (dark ? 0 : 100) : dark ? 90 : 30, secondary: mono ? (dark ? 90 : 10) : dark ? 90 : 30, tertiary: mono ? (dark ? 0 : 100) : dark ? 90 : 30, error: mono ? (dark ? 90 : 10) : dark ? 90 : 30 }
  const set = { primary: mono ? [40, 30, 100, 90] : [90, 80, 10, 30], secondary: mono ? [80, 70, 10, 25] : [90, 80, 10, 30], tertiary: mono ? [40, 30, 100, 90] : [90, 80, 10, 30] }
  // Two tones that belong together stay ten apart, and out of the middle, where nothing reads on them.
  function pair(near, far, dir, together) {
    if ((far - near) * dir < 10) { far = clamp(near + 10 * dir, 0, 100); if ((far - near) * dir < 10) near = clamp(far - 10 * dir, 0, 100) }
    const mid = (v) => v >= 50 && v < 60, safe = dir > 0 ? 60 : 49, past = () => dir > 0 ? Math.max(far, safe + 10) : Math.min(far, safe - 10)
    if (mid(near)) { far = past(); near = safe }
    else if (mid(far)) { if (together) { far = past(); near = safe } else far = safe }
    return [near, far]
  }
  const dir = dark ? 1 : -1
  for (const [name, k] of FAMILIES) {
    const two = pair(box[name], on(top, 4.5, main[name]), dir, false)
    put(name + "Container", k, two[0])
    put(name, k, two[1])
    put("on" + cap(name), k, on(two[1], 7, text[name]))
    put("on" + cap(name) + "Container", k, on(two[0], 4.5, faithful && name !== "error" ? readable(box[name], 4.5) : boxed[name]))
    if (name === "error") continue
    const f = set[name], both = dark ? pair(f[1], f[0], 1, true).reverse() : pair(f[0], f[1], -1, true)
    // Text has to read on both of them.
    const on2 = (want, t) => {
      t = on(both[1], want, t)
      const up = Math.max(both[0], both[1]), down = Math.min(both[0], both[1])
      if (ratio(up, t) >= want && ratio(down, t) >= want) return t
      const a = lighter(up, want), b = darker(down, want)
      if (Math.round(both[0]) < 60 || Math.round(both[1]) < 60) return a < 0 ? 100 : a
      return a >= 0 && b < 0 ? a : Math.max(0, b)
    }
    put(name + "Fixed", k, both[0])
    put(name + "FixedDim", k, both[1])
    put("on" + cap(name) + "Fixed", k, on2(7, f[2]))
    put("on" + cap(name) + "FixedVariant", k, on2(4.5, f[3]))
  }
  put("inversePrimary", "p", on(inv, 4.5, dark ? 40 : 80))
  return out
}

// ---- the whole scheme ----
const STYLES = ["neutral", "tonalspot", "vibrant", "expressive", "fidelity", "content", "rainbow", "fruitsalad", "monochrome"]
// Well known palettes that terminals and the named colours start from: Gruvbox and Catppuccin.
const TERM = {
  dark: [0x282828, 0xcc241d, 0x98971a, 0xd79921, 0x458588, 0xb16286, 0x689d6a, 0xa89984, 0x928374, 0xfb4934, 0xb8bb26, 0xfabd2f, 0x83a598, 0xd3869b, 0x8ec07c, 0xebdbb2],
  light: [0xfbf1c7, 0xcc241d, 0x98971a, 0xd79921, 0x458588, 0xb16286, 0x689d6a, 0x7c6f64, 0x928374, 0x9d0006, 0x79740e, 0xb57614, 0x076678, 0x8f3f71, 0x427b58, 0x3c3836]
}
const NAMES = ["rosewater", "flamingo", "pink", "mauve", "red", "maroon", "peach", "yellow", "green", "teal", "sky", "sapphire", "blue", "lavender"]
const NAMED = {
  dark: [0xf5e0dc, 0xf2cdcd, 0xf5c2e7, 0xcba6f7, 0xf38ba8, 0xeba0ac, 0xfab387, 0xf9e2af, 0xa6e3a1, 0x94e2d5, 0x89dceb, 0x74c7ec, 0x89b4fa, 0xb4befe],
  light: [0xdc8a78, 0xdd7878, 0xea76cb, 0x8839ef, 0xd20f39, 0xe64553, 0xfe640b, 0xdf8e1d, 0x40a02b, 0x179299, 0x04a5e5, 0x209fb5, 0x1e66f5, 0x7287fd]
}
const KDE = [["klink", 0x2980b9], ["kvisited", 0x9b59b6], ["knegative", 0xda4453], ["kneutral", 0xf67400], ["kpositive", 0x27ae60]]

const made = {}      // the last few, since the settings page and the shell ask for the same ones
let order = []
function scheme(seed, dark, style) {
  const n = number(seed), id = [n, dark, style].join()
  if (made[id]) return made[id]
  const out = build(n, dark, STYLES.includes(style) ? style : "tonalspot")
  made[id] = out
  order.push(id)
  if (order.length > 24) delete made[order.shift()]
  return out
}
function build(n, dark, style) {
  const s = hct(n), P = palettes(s, dark, style), mono = style === "monochrome", quiet = style === "neutral"
  const now = ["neutral", "tonalspot", "vibrant", "expressive"].includes(style)
  const raw = now ? roles2025(P, dark, style) : roles2021(P, dark, style, s), out = {}
  for (const [name, k] of [["primary", "p"], ["secondary", "s"], ["tertiary", "t"], ["neutral", "n"], ["neutralVariant", "v"], ["error", "e"]]) raw[name + "PaletteKeyColour"] = shade(P[k], keyTone(P[k]))

  // Neutral takes even more colour away than Material does, and Monochrome all of it.
  const calm = (x) => { const v = hct(x); return solve(v.h, v.c - 15, v.t) }
  const grey = (x) => { const t = hct(x).t; return solve(0, 0, dark ? t + (100 - t) * 0.65 : t * 0.65) }
  for (const k in raw) out[k] = hex(quiet ? calm(raw[k]) : raw[k])
  out.background = out.surface
  out.onBackground = out.onSurface
  out.surfaceVariant = out.surfaceContainerHighest
  out.surfaceTint = now ? out.primary : hex(shade(P.p, dark ? 80 : 40))
  out.shadow = out.scrim = "#000000"

  // Colours with a meaning of their own come halfway to the wallpaper's hue.
  function blend(x, to, brighter) {
    if (mono) return hex(grey(x))
    const a = hct(x), b = hct(to), way = turn(b.h - a.h) <= 180 ? 1 : -1, m = hct(solve(turn(a.h + way * Math.min(apart(a.h, b.h) / 2, 100)), a.c, a.t))
    const lit = hct(solve(m.h, m.c, m.t * (1 + brighter)))
    return hex(quiet ? solve(lit.h, lit.c - 15, lit.t) : lit.n)
  }
  const mode = dark ? "dark" : "light", key = raw.primaryPaletteKeyColour
  TERM[mode].forEach((x, i) => out["term" + i] = blend(x, key, dark ? (i < 8 ? 0.35 : 0.2) : i < 8 ? -0.2 : -0.35))
  NAMED[mode].forEach((x, i) => out[NAMES[i]] = blend(x, key, dark ? 0.05 : -0.2))
  for (const [name, x] of KDE) { out[name] = blend(x, raw.primary, 0.1); out[name + "Selection"] = blend(x, raw.onPrimaryFixedVariant, 0.1) }
  const plain = (x) => hex(mono ? grey(x) : quiet ? calm(x) : x)
  out.success = plain(dark ? 0xb5ccba : 0x4f6354)
  out.onSuccess = plain(dark ? 0x213528 : 0xffffff)
  out.successContainer = plain(dark ? 0x374b3e : 0xd1e8d5)
  out.onSuccessContainer = plain(dark ? 0xd1e9d6 : 0x0c1f13)
  // Material has no warning. This one is ours: amber in the same tones, and it keeps its hue so it always reads as one.
  const amber = pal(70, mono ? 0 : quiet ? 24 : 48)
  out.warning = hex(shade(amber, dark ? 80 : 40))
  out.onWarning = hex(shade(amber, dark ? 20 : 100))
  out.warningContainer = hex(shade(amber, dark ? 30 : 90))
  out.onWarningContainer = hex(shade(amber, dark ? 90 : 10))
  return out
}

// ---- pictures ----
// `colours` are samples that each stand for an equal part of the picture, as Quickshell's ColorQuantizer gives them.
// The seed is a colour that is vivid and that much of the picture agrees with, so one bright speck doesn't decide it.
function analyse(colours) {
  const list = Array.from(colours || []).map(number), all = list.length
  if (!all) return null
  let r = 0, g = 0, b = 0, p = 0, q = 0, pp = 0, qq = 0
  for (const n of list) {
    const x = n >> 16, y = n >> 8 & 255, z = n & 255, u = x - y, v = (x + y) / 2 - z
    r += x; g += y; b += z; p += u; q += v; pp += u * u; qq += v * v
  }
  p /= all; q /= all
  const vivid = Math.sqrt(Math.max(0, pp / all - p * p) + Math.max(0, qq / all - q * q)) + 0.3 * Math.sqrt(p * p + q * q)
  const tone = toneOf(Math.round(r / all) << 16 | Math.round(g / all) << 8 | Math.round(b / all))

  const seen = list.map(hct), share = new Array(360).fill(0), near = new Array(360).fill(0)
  for (const x of seen) share[Math.floor(x.h) % 360] += 1 / all
  for (let h = 0; h < 360; h++) if (share[h]) for (let i = h - 14; i < h + 16; i++) near[(i + 360) % 360] += share[h]
  let best = null, top = -Infinity
  for (const x of seen) {
    const part = near[Math.round(x.h) % 360]
    if (x.c < 5 || part <= 0.01) continue
    const score = part * 70 + (x.c - 48) * (x.c < 48 ? 0.1 : 0.3)
    if (score > top) { top = score; best = x }
  }
  return { seed: hex(best ? best.n : 0x4285f4), vivid: vivid, tone: tone, dark: tone <= 60, style: vivid < 10 ? "neutral" : vivid < 20 ? "content" : "tonalspot" }
}
