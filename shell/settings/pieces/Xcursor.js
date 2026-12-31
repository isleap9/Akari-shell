.pragma library
// Xcursor files hold one picture per size: an "Xcur" header, a table of contents, then the chunks.
// Pick the picture nearest the size a settings card shows, scale it, and return straight-alpha RGBA for a Canvas.
function picture(bytes, size) {
  try {
    if (!bytes || bytes.byteLength < 16) return null
    const dv = new DataView(bytes), u32 = (at) => dv.getUint32(at, true)
    if (u32(0) !== 0x72756358) return null
    const header = u32(4), count = u32(12)
    if (header < 16 || header + count * 12 > bytes.byteLength) return null
    let best = null, nearest = Infinity
    for (let i = 0; i < count; i++) {
      const at = header + i * 12
      if (u32(at) !== 0xfffd0002) continue
      const nominal = u32(at + 4), pos = u32(at + 8)
      if (pos + 36 > bytes.byteLength) continue
      const chunk = u32(pos), w = u32(pos + 16), h = u32(pos + 20)
      if (chunk < 36 || !w || !h || w > 1024 || h > 1024 || pos + chunk + w * h * 4 > bytes.byteLength) continue
      const gap = Math.abs(nominal - size)
      if (!best || gap < nearest || (gap === nearest && nominal > best.nominal)) best = { nominal: nominal, at: pos + chunk, w: w, h: h }
      if (gap < nearest) nearest = gap
    }
    if (!best) return null
    // The file stores premultiplied ARGB, little endian, right after the chunk header.
    const w = best.w, h = best.h, src = new Uint8Array(w * h * 4)
    for (let i = 0, at = best.at; i < w * h; i++, at += 4) {
      const v = u32(at)
      src[i * 4] = (v >>> 16) & 255; src[i * 4 + 1] = (v >>> 8) & 255; src[i * 4 + 2] = v & 255; src[i * 4 + 3] = (v >>> 24) & 255
    }
    const target = Math.max(1, Math.round(size)), k = Math.min(target / w, target / h)
    const ow = Math.max(1, Math.round(w * k)), oh = Math.max(1, Math.round(h * k)), out = new Uint8ClampedArray(ow * oh * 4)
    for (let y = 0; y < oh; y++) {
      const sy = (y + 0.5) * h / oh - 0.5, y0 = Math.floor(sy), fy = sy - y0
      const ya = Math.max(0, Math.min(h - 1, y0)), yb = Math.max(0, Math.min(h - 1, y0 + 1)), wa = 1 - fy
      for (let x = 0; x < ow; x++) {
        const sx = (x + 0.5) * w / ow - 0.5, x0 = Math.floor(sx), fx = sx - x0
        const xa = Math.max(0, Math.min(w - 1, x0)), xb = Math.max(0, Math.min(w - 1, x0 + 1))
        const w00 = (1 - fx) * wa, w10 = fx * wa, w01 = (1 - fx) * fy, w11 = fx * fy
        const i00 = (ya * w + xa) * 4, i10 = (ya * w + xb) * 4, i01 = (yb * w + xa) * 4, i11 = (yb * w + xb) * 4
        const a = src[i00 + 3] * w00 + src[i10 + 3] * w10 + src[i01 + 3] * w01 + src[i11 + 3] * w11
        if (a < 0.5) continue
        const o = (y * ow + x) * 4, lit = 255 / a
        out[o] = Math.round((src[i00] * w00 + src[i10] * w10 + src[i01] * w01 + src[i11] * w11) * lit)
        out[o + 1] = Math.round((src[i00 + 1] * w00 + src[i10 + 1] * w10 + src[i01 + 1] * w01 + src[i11 + 1] * w11) * lit)
        out[o + 2] = Math.round((src[i00 + 2] * w00 + src[i10 + 2] * w10 + src[i01 + 2] * w01 + src[i11 + 2] * w11) * lit)
        out[o + 3] = Math.round(a)
      }
    }
    return { w: ow, h: oh, data: out }
  } catch (e) { return null }
}
