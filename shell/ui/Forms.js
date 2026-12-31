.pragma library
// Material 3 Expressive's shapes, worked out from their published corner points: each becomes 180 distances from the
// middle, so any shape can turn into any other. A corner is [x, y, rounding].
var N = 180
var P = {
  slanted: [[[0.926, 0.97, 0.189], [-0.021, 0.967, 0.187]], 2], arrow: [[[0.5, 0.892, 0.313], [-0.216, 1.05, 0.207], [0.499, -0.16, 0.215], [1.225, 1.06, 0.211]], 1],
  pill: [[[0.961, 0.039, 0.426], [1.001, 0.428, 0], [1, 0.609, 1]], 2, true], diamond: [[[0.5, 1.096, 0.151], [0.04, 0.5, 0.159]], 2],
  clam: [[[0.171, 0.841, 0.159], [-0.02, 0.5, 0.14], [0.17, 0.159, 0.159]], 2], pentagon: [[[0.5, -0.009, 0.172], [1.03, 0.365, 0.164], [0.828, 0.97, 0.169]], 1, true],
  gem: [[[0.499, 1.023, 0.241], [-0.005, 0.792, 0.208], [0.073, 0.258, 0.228], [0.433, 0, 0.491]], 1, true],
  verysunny: [[[0.5, 1.08, 0.085], [0.358, 0.843, 0.085]], 8], cookie4: [[[1.237, 1.236, 0.258], [0.5, 0.918, 0.233]], 4], cookie6: [[[0.723, 0.884, 0.394], [0.5, 1.099, 0.398]], 6],
  clover4: [[[0.5, 0.074, 0], [0.725, -0.099, 0.476]], 4, true], softburst: [[[0.193, 0.277, 0.053], [0.176, 0.055, 0.053]], 10]
}
var STAR = { sunny: [8, 0.8, 0.15], cookie7: [7, 0.75, 0.5], cookie9: [9, 0.8, 0.5], cookie12: [12, 0.8, 0.5] }
var done = {}

function corners(kind) {
  var out = [], i, k, a
  if (kind === "square") return [[0, 0, 0.3], [1, 0, 0.3], [1, 1, 0.3], [0, 1, 0.3]]
  if (kind === "triangle") { for (i = 0; i < 3; i++) { a = i * 2 * Math.PI / 3 - Math.PI / 2; out.push([Math.cos(a), Math.sin(a), 0.2]) } return out }
  if (STAR[kind]) { var s = STAR[kind]; for (i = 0; i < s[0] * 2; i++) { a = i * Math.PI / s[0] - Math.PI / 2; var r = i % 2 ? s[1] : 1; out.push([r * Math.cos(a), r * Math.sin(a), s[2]]) } return out }
  var d = P[kind], pts = d[0], reps = d[1] * (d[2] ? 2 : 1), part = 2 * Math.PI / reps
  var ang = pts.map(function (p) { return Math.atan2(p[1] - 0.5, p[0] - 0.5) }), len = pts.map(function (p) { return Math.hypot(p[0] - 0.5, p[1] - 0.5) })
  for (k = 0; k < reps; k++) for (i = 0; i < pts.length; i++) {
    var back = d[2] && k % 2, j = back ? pts.length - 1 - i : i
    if (back && j === 0) continue
    a = part * k + (back ? part - ang[j] + 2 * ang[0] : ang[j])
    out.push([0.5 + len[j] * Math.cos(a), 0.5 + len[j] * Math.sin(a), pts[j][2]])
  }
  return out
}
function outline(v) {
  var n = v.length, out = [], c = [], i
  function to(a, b) { var l = Math.hypot(b[0] - a[0], b[1] - a[1]) || 1e-6; return [(b[0] - a[0]) / l, (b[1] - a[1]) / l, l] }
  for (i = 0; i < n; i++) { var p = to(v[i], v[(i + n - 1) % n]), q = to(v[i], v[(i + 1) % n]), h = Math.acos(Math.max(-1, Math.min(1, p[0] * q[0] + p[1] * q[1]))) / 2; c.push({ p: p, q: q, h: h, cut: v[i][2] / Math.max(0.01, Math.tan(h)) }) }
  for (i = 0; i < n; i++) {
    var o = c[i], fit = Math.min(1, o.p[2] / Math.max(1e-6, o.cut + c[(i + n - 1) % n].cut), o.q[2] / Math.max(1e-6, o.cut + c[(i + 1) % n].cut)), cut = o.cut * fit
    if (cut < 1e-4 || o.h > 1.56) { out.push([v[i][0], v[i][1]]); continue }
    var r = cut * Math.tan(o.h), bx = o.p[0] + o.q[0], by = o.p[1] + o.q[1], bl = Math.hypot(bx, by), m = r / Math.sin(o.h), cx = v[i][0] + bx / bl * m, cy = v[i][1] + by / bl * m
    var a = Math.atan2(v[i][1] + o.p[1] * cut - cy, v[i][0] + o.p[0] * cut - cx), b = Math.atan2(v[i][1] + o.q[1] * cut - cy, v[i][0] + o.q[0] * cut - cx), w = b - a
    while (w > Math.PI) w -= 2 * Math.PI
    while (w < -Math.PI) w += 2 * Math.PI
    for (var s = 0; s <= 10; s++) out.push([cx + r * Math.cos(a + w * s / 10), cy + r * Math.sin(a + w * s / 10)])
  }
  return out
}
function radii(kind) {
  if (done[kind]) return done[kind]
  var out = [], i, k
  if (kind === "oval") { for (i = 0; i < N; i++) { var t = i / N * 2 * Math.PI + Math.PI / 4 - Math.PI / 2; out.push(0.5 / Math.hypot(Math.cos(t), Math.sin(t) / 0.64) * 1.19) } return done[kind] = out }
  if (!P[kind] && !STAR[kind] && kind !== "square" && kind !== "triangle") { for (i = 0; i < N; i++) out.push(0.5); return done[kind] = out }
  var o = outline(corners(kind)), xs = o.map(function (p) { return p[0] }), ys = o.map(function (p) { return p[1] })
  var x0 = Math.min.apply(null, xs), x1 = Math.max.apply(null, xs), y0 = Math.min.apply(null, ys), y1 = Math.max.apply(null, ys), z = Math.max(x1 - x0, y1 - y0), mx = (x0 + x1) / 2, my = (y0 + y1) / 2
  o = o.map(function (p) { return [(p[0] - mx) / z, (p[1] - my) / z] })
  for (i = 0; i < N; i++) {
    var a = i / N * 2 * Math.PI, dx = Math.sin(a), dy = -Math.cos(a), best = 0
    for (k = 0; k < o.length; k++) {
      var p = o[k], q = o[(k + 1) % o.length], ex = q[0] - p[0], ey = q[1] - p[1], det = ex * dy - ey * dx
      if (Math.abs(det) < 1e-9) continue
      var far = (ex * p[1] - ey * p[0]) / det, u = (dx * p[1] - dy * p[0]) / det
      if (u >= -1e-6 && u <= 1 + 1e-6 && far > best) best = far
    }
    out.push(best || 0.4)
  }
  return done[kind] = out
}
