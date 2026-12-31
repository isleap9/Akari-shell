.pragma library
// Shared field logic for the Wallhaven filter views (the frame panel and Settings).

function inkFor(hex) {
  const r = parseInt(hex.slice(0, 2), 16), g = parseInt(hex.slice(2, 4), 16), b = parseInt(hex.slice(4, 6), 16)
  return (r * 299 + g * 587 + b * 114) / 1000 > 150 ? "#000000" : "#ffffff"
}

function read(w) {
  return {
    min: w.atleast,
    exact: w.resolutions,
    ratio: w.ratios,
    seed: w.seed,
    key: w.apiKey
  }
}

function write(w, f) {
  w.atleast = String(f.min ?? "").trim()
  w.resolutions = String(f.exact ?? "")
  w.ratios = String(f.ratio ?? "")
  w.seed = String(f.seed ?? "")
}
