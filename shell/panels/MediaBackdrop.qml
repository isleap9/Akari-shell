import QtQuick
import qs.core
import qs.services
import qs.ui

// The faint shapes behind the Media tab. Every opening rolls a new scene:
// a different motion, count, shape family, tint, size spread and speed.
Item {
  id: root
  property bool playing: false
  clip: true

  readonly property real w: width > 0 ? width : 1000
  readonly property real h: height > 0 ? height : 320
  readonly property var kinds: ["circle", "oval", "square", "triangle", "pill", "diamond", "gem", "pentagon", "clam", "slanted", "arrow", "sunny", "verysunny", "cookie4", "cookie6", "cookie7", "cookie9", "cookie12", "clover4", "softburst"]
  readonly property var organic: ["circle", "oval", "clam", "sunny", "verysunny", "cookie4", "cookie6", "cookie7", "cookie9", "cookie12", "clover4", "softburst"]
  readonly property var geometric: ["circle", "square", "triangle", "pill", "diamond", "gem", "pentagon", "slanted", "arrow"]
  readonly property var tints: [Cover.primaryC, Cover.secondC, Cover.thirdC, Theme.faint, Cover.accent]
  readonly property var darkTone: [0.22, 0.22, 0.06, 0.2, 0.11]
  readonly property var lightTone: [0.42, 0.42, 0.1, 0.25, 0.18]
  property string scene: "drift"
  property var specs: []
  property real elapsed: 0

  function pick(a) { return a[Math.floor(Math.random() * a.length)] }
  function between(a, b) { return a + Math.random() * (b - a) }
  function sign() { return Math.random() < 0.5 ? -1 : 1 }
  function tint() { const r = Math.random(); return r < 0.24 ? 0 : r < 0.48 ? 1 : r < 0.7 ? 2 : r < 0.88 ? 3 : 4 }

  function sizeFor(sc) {
    if (sc === "wave") return Math.random() < 0.12 ? between(68, 98) : between(16, 58)
    if (sc === "rise" || sc === "fall") return Math.random() < 0.1 ? between(100, 150) : between(20, 78)
    return Math.random() < 0.14 ? between(118, 185) : between(24, 92)
  }

  function roll() {
    scene = pick(["drift", "rise", "fall", "orbit", "wave", "bloom"])
    const sc = scene, fam = Math.random()
    const pool = fam < 0.4 ? organic : fam < 0.72 ? geometric : kinds
    const range = ({ drift: [10, 18], rise: [10, 18], fall: [10, 18], orbit: [9, 16], wave: [14, 22], bloom: [10, 16] })[sc]
    const count = Math.round(between(range[0], range[1]))
    const flow = sign()
    const wave = { waves: between(0.9, 1.8), freq: between(0.45, 1.1), rows: Math.floor(between(2, 4)) }
    const phases = []
    for (let i = 0; i < wave.rows; i++) phases.push(between(0, Math.PI * 2))
    const out = []
    for (let i = 0; i < count; i++) {
      const z = sizeFor(sc), big = z > 96
      const sp = {
        kind: pick(pool), size: z, tint: tint(), alpha: between(0.62, 1.15) * (big ? 0.55 : 1),
        rot: between(0, 360), phase: between(0, Math.PI * 2), spin: sign() * between(1.5, 10)
      }
      if (sc === "drift") {
        sp.u = Math.random(); sp.v = Math.random()
        sp.vx = sign() * between(0.004, 0.017); sp.vy = sign() * between(0.012, 0.052)
        sp.spin = sign() * between(2, 14)
      } else if (sc === "rise") {
        sp.u = between(0.06, 0.94); sp.v = Math.random()
        sp.vy = between(0.025, 0.06); sp.sway = between(0.01, 0.04); sp.freq = between(0.35, 0.85)
      } else if (sc === "fall") {
        sp.u = between(0.06, 0.94); sp.v = Math.random()
        sp.vy = between(0.03, 0.07); sp.sway = between(0.008, 0.04); sp.freq = between(0.5, 1.2); sp.flutter = between(16, 52)
      } else if (sc === "orbit") {
        sp.cx = 0.5 + between(-0.06, 0.06); sp.cy = 0.5 + between(-0.04, 0.04)
        sp.rx = between(0.18, 0.44); sp.ry = between(0.18, 0.42)
        sp.a = between(0, Math.PI * 2); sp.omega = sign() * between(0.05, 0.16)
      } else if (sc === "wave") {
        const row = i % wave.rows, per = Math.ceil(count / wave.rows), k = Math.floor(i / wave.rows)
        sp.u = (k + between(0.1, 0.9)) / Math.max(1, per)
        sp.v = (row + 0.5) / wave.rows + between(-0.05, 0.05)
        sp.vx = flow * between(0.004, 0.01)
        sp.waves = wave.waves; sp.freq = wave.freq; sp.phase = phases[row] + between(-0.2, 0.2)
        sp.amp = between(0.035, 0.09); sp.tilt = between(10, 22); sp.rot = between(-30, 30)
      } else {
        sp.u = Math.random(); sp.v = Math.random()
        sp.rate = between(0.25, 0.85); sp.range = between(0.08, 0.24); sp.glow = between(0.15, 0.38)
      }
      out.push(sp)
    }
    elapsed = 0
    specs = out
  }

  function place(s, t) {
    const sp = s.spec, W = root.w, H = root.h, z = sp.size
    s.scale = 1; s.pulse = 1; s.rotation = sp.rot
    if (root.scene === "rise") {
      s.x = (sp.u + Math.sin(t * sp.freq + sp.phase) * sp.sway) * W - z / 2
      s.y = sp.v * Math.max(0, H - z)
    } else if (root.scene === "fall") {
      const sw = Math.sin(t * sp.freq + sp.phase)
      s.x = (sp.u + sw * sp.sway) * W - z / 2
      s.y = sp.v * Math.max(0, H - z)
      s.rotation = sp.rot + sw * sp.flutter
    } else if (root.scene === "orbit") {
      const a = sp.a + t * sp.omega
      s.x = (sp.cx + Math.cos(a) * sp.rx) * W - z / 2
      s.y = (sp.cy + Math.sin(a) * sp.ry) * H - z / 2
    } else if (root.scene === "wave") {
      const arg = sp.u * Math.PI * 2 * sp.waves + t * sp.freq + sp.phase
      s.x = sp.u * W - z / 2
      s.y = (sp.v + Math.sin(arg) * sp.amp) * H - z / 2
      s.rotation = sp.rot + Math.cos(arg) * sp.tilt
    } else {
      s.x = sp.u * Math.max(0, W - z); s.y = sp.v * Math.max(0, H - z)
      if (root.scene === "bloom") {
        const beat = Math.sin(t * sp.rate + sp.phase)
        s.scale = 1 + beat * sp.range
        s.pulse = (1 - sp.glow) + sp.glow * (0.5 + 0.5 * beat)
      }
    }
  }

  function placeAll() {
    for (let i = 0; i < rep.count; i++) { const s = rep.itemAt(i); if (s) place(s, elapsed) }
  }

  Component.onCompleted: roll()
  onWidthChanged: placeAll()
  onHeightChanged: placeAll()

  Repeater {
    id: rep
    model: root.specs
    Form {
      id: shape
      required property var modelData
      required property int index
      property var spec: modelData
      property real pulse: 1
      readonly property real baseTone: (Theme.dark ? root.darkTone : root.lightTone)[spec.tint] * spec.alpha
      kind: spec.kind
      size: spec.size
      color: root.tints[spec.tint] ?? Cover.primaryC
      opacity: baseTone * pulse
      Component.onCompleted: root.place(shape, root.elapsed)
    }
  }

  FrameAnimation {
    id: anim
    running: root.playing && root.visible && Cfg.o.motion.speed > 0
    onTriggered: {
      const dt = Math.min(0.05, Math.max(0.001, frameTime)) * Cfg.o.motion.speed / 100
      root.elapsed += dt
      const t = root.elapsed, W = root.w, H = root.h, sc = root.scene
      for (let i = 0; i < rep.count; i++) {
        const s = rep.itemAt(i)
        if (!s) continue
        const sp = s.spec, z = sp.size
        if (sc === "drift") {
          s.x += sp.vx * W * dt; s.y += sp.vy * H * dt; s.rotation += sp.spin * dt
          if (s.x + z < 0) s.x = W; else if (s.x > W) s.x = -z
          if (s.y + z < 0) s.y = H; else if (s.y > H) s.y = -z
        } else if (sc === "rise") {
          s.y -= sp.vy * H * dt; s.rotation += sp.spin * dt
          s.x = (sp.u + Math.sin(t * sp.freq + sp.phase) * sp.sway) * W - z / 2
          if (s.y + z < 0) { s.y = H + z * 0.2; sp.u = between(0.08, 0.92) }
        } else if (sc === "fall") {
          const sw = Math.sin(t * sp.freq + sp.phase)
          s.y += sp.vy * H * dt
          s.x = (sp.u + sw * sp.sway) * W - z / 2
          s.rotation = sp.rot + sw * sp.flutter
          if (s.y > H + z * 0.2) { s.y = -z; sp.u = between(0.08, 0.92) }
        } else if (sc === "orbit") {
          const a = sp.a + t * sp.omega
          s.x = (sp.cx + Math.cos(a) * sp.rx) * W - z / 2
          s.y = (sp.cy + Math.sin(a) * sp.ry) * H - z / 2
          s.rotation += sp.spin * dt
        } else if (sc === "wave") {
          sp.u += sp.vx * dt
          if (sp.u > 1.06) sp.u -= 1.12; else if (sp.u < -0.06) sp.u += 1.12
          const arg = sp.u * Math.PI * 2 * sp.waves + t * sp.freq + sp.phase
          s.x = sp.u * W - z / 2
          s.y = (sp.v + Math.sin(arg) * sp.amp) * H - z / 2
          s.rotation = sp.rot + Math.cos(arg) * sp.tilt
        } else {
          const beat = Math.sin(t * sp.rate + sp.phase)
          s.scale = 1 + beat * sp.range
          s.pulse = (1 - sp.glow) + sp.glow * (0.5 + 0.5 * beat)
          s.rotation += sp.spin * dt
        }
      }
    }
  }
}
