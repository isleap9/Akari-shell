pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Searches wallhaven.cc with its search filters and downloads a chosen picture into the wallpaper folder.
Singleton {
  id: root
  readonly property string endpoint: "https://wallhaven.cc/api/v1/search"
  readonly property var sortOptions: [["auto", "Automatic"], ["relevance", "Relevance"], ["date_added", "Date added"], ["views", "Views"], ["favorites", "Favorites"], ["toplist", "Toplist"], ["hot", "Hot"], ["random", "Random"]]
  readonly property var topRanges: [["1d", "Today"], ["3d", "3 days"], ["1w", "Week"], ["1M", "Month"], ["3M", "3 months"], ["6M", "6 months"], ["1y", "Year"]]
  readonly property var ratioOptions: [["landscape", "All wide"], ["portrait", "All portrait"], ["16x9", "16:9"], ["16x10", "16:10"], ["21x9", "21:9"], ["32x9", "32:9"], ["48x9", "48:9"], ["1x1", "1:1"], ["3x2", "3:2"], ["4x3", "4:3"], ["5x4", "5:4"], ["9x16", "9:16"], ["10x16", "10:16"], ["9x18", "9:18"]]
  readonly property var minResOptions: ["1280x720", "1600x900", "1920x1080", "1920x1200", "2560x1440", "2560x1600", "3440x1440", "3840x2160"]
  readonly property var exactResOptions: ["1280x720", "1280x800", "1280x960", "1280x1024", "1600x900", "1600x1000", "1600x1200", "1600x1280", "1920x1080", "1920x1200", "1920x1440", "1920x1536", "2560x1080", "2560x1440", "2560x1600", "2560x1920", "2560x2048", "3440x1440", "3840x1600", "3840x2160", "3840x2400", "3840x2880", "3840x3072"]
  readonly property var colorOptions: ["660000", "990000", "cc0000", "cc3333", "ea4c88", "993399", "663399", "333399", "0066cc", "0099cc", "66cccc", "77cc33", "669900", "336600", "666600", "999900", "cccc33", "ffff00", "ffcc33", "ff9900", "ff6600", "cc6633", "996633", "663300", "000000", "999999", "cccccc", "ffffff", "424153"]

  property string query: ""
  property int page: 0
  property int lastPage: 0
  property int total: 0
  property bool loading: false
  property string error: ""
  property string savingId: ""
  property string savedPath: ""
  property string keyNote: ""
  property int _seq: 0
  property var _req: null
  property var _done: null
  property var _fail: null
  property string _metaSeed: ""

  // Filters, sent with every search.
  property bool general: true
  property bool anime: true
  property bool people: true
  property bool sfw: true
  property bool sketchy: false
  property bool nsfw: false
  property string sorting: "auto"          // auto picks relevance for a search, toplist otherwise
  property string order: "desc"
  property string topRange: "1M"
  property string resMode: "atleast"       // any | atleast | exact
  property string atleast: "1920x1080"
  property string resolutions: ""          // comma separated exact resolutions
  property string ratios: ""               // comma separated ratios or landscape / portrait
  property string colors: ""               // one Wallhaven colour, without #
  property string seed: ""                 // optional seed for random sorting
  property string apiKey: ""               // from ~/.config/akari/wallhaven.key
  property bool _filtersLoaded: false
  readonly property string filterState: JSON.stringify({
    general, anime, people, sfw, sketchy, sorting, order, topRange, resMode, atleast, resolutions, ratios, colors, seed
  })
  onFilterStateChanged: if (_filtersLoaded) filterSave.restart()

  readonly property string categories: (general ? "1" : "0") + (anime ? "1" : "0") + (people ? "1" : "0")
  readonly property string purity: (sfw ? "1" : "0") + (sketchy ? "1" : "0") + (nsfw ? "1" : "0")
  readonly property string effectiveSort: sorting === "auto" ? (query ? "relevance" : "toplist") : sorting
  readonly property string issue: check()
  readonly property int filterCount: {
    let n = 0
    if (categories !== "111") n++
    if (purity !== "100") n++
    if (sorting !== "auto") n++
    if (order !== "desc") n++
    if (resMode === "any") n++
    else if (resMode === "exact" && resolutionsList().length) n++
    else if (resMode === "atleast" && String(atleast).trim() !== "1920x1080") n++
    if (ratiosList().length) n++
    if (colors) n++
    if (effectiveSort === "toplist" && topRange !== "1M") n++
    if (effectiveSort === "random" && String(seed).trim()) n++
    return n
  }
  readonly property int count: matches.count
  readonly property var items: matches      // ListModel for the grid; rows keep their place when more load

  function itemAt(i) {
    if (i < 0 || i >= matches.count) return null
    const m = matches.get(i)
    return { id: m.wid, path: m.path, thumb: m.thumb, resolution: m.resolution }
  }
  function resolutionsList() { return String(resolutions).split(/[,\s]+/).map((s) => s.trim().toLowerCase()).filter((s) => s) }
  function ratiosList() { return String(ratios).split(/[,\s]+/).map((s) => s.trim().toLowerCase()).filter((s) => s) }
  function resolutionOk(r) { return /^\d{3,5}x\d{3,5}$/.test(r) }
  function ratioOk(r) { return r === "landscape" || r === "portrait" || /^\d{1,2}x\d{1,2}$/.test(r) }

  function toggleCategory(k) {
    const next = !root[k]
    if (!next && !["general", "anime", "people"].some((x) => x !== k && root[x])) return
    root[k] = next
  }
  function togglePurity(k) {
    const next = !root[k]
    if (!next && !["sfw", "sketchy", "nsfw"].some((x) => x !== k && root[x])) return
    root[k] = next
  }
  function hasResolution(r) { return resolutionsList().includes(r) }
  function toggleResolution(r) {
    const list = resolutionsList(), i = list.indexOf(r)
    if (i >= 0) list.splice(i, 1); else list.push(r)
    resolutions = list.join(", ")
  }
  function hasRatio(r) { return ratiosList().includes(r) }
  function toggleRatio(r) {
    const list = ratiosList(), i = list.indexOf(r)
    if (i >= 0) list.splice(i, 1); else list.push(r)
    ratios = list.join(", ")
  }
  function setColor(c) { colors = colors === c ? "" : c }
  function resetFilters() {
    general = true; anime = true; people = true
    sfw = true; sketchy = false; nsfw = false
    sorting = "auto"; order = "desc"; topRange = "1M"
    resMode = "atleast"; atleast = "1920x1080"; resolutions = ""
    ratios = ""; colors = ""; seed = ""
  }
  function loadFilters(text) {
    let d
    try { d = JSON.parse(text) } catch (e) { return }
    if (!d || typeof d !== "object") return
    const b = (k, fallback) => typeof d[k] === "boolean" ? d[k] : fallback
    const str = (k, fallback) => typeof d[k] === "string" ? d[k] : fallback
    general = b("general", general); anime = b("anime", anime); people = b("people", people)
    if (!general && !anime && !people) general = true
    sfw = b("sfw", sfw); sketchy = b("sketchy", sketchy); nsfw = false
    if (!sfw && !sketchy) sfw = true
    if (sortOptions.some((x) => x[0] === d.sorting)) sorting = d.sorting
    if (d.order === "asc" || d.order === "desc") order = d.order
    if (topRanges.some((x) => x[0] === d.topRange)) topRange = d.topRange
    if (["any", "atleast", "exact"].includes(d.resMode)) resMode = d.resMode
    if (typeof d.atleast === "string") atleast = d.atleast
    if (typeof d.resolutions === "string") resolutions = d.resolutions
    if (typeof d.ratios === "string") ratios = d.ratios
    if (typeof d.colors === "string") colors = colorOptions.includes(d.colors) ? d.colors : ""
    if (typeof d.seed === "string") seed = d.seed
  }
  function check() {
    if (!general && !anime && !people) return "Choose at least one category"
    if (!sfw && !sketchy && !nsfw) return "Choose at least one purity"
    if (nsfw && !apiKey) return "NSFW needs a Wallhaven API key. Add one under Account in Filters."
    const min = String(atleast).trim().toLowerCase()
    if (resMode === "atleast" && min && !resolutionOk(min)) return "Minimum resolution should look like 1920x1080"
    if (resMode === "exact" && resolutionsList().some((r) => !resolutionOk(r))) return "Resolutions should look like 1920x1080, 2560x1440"
    if (ratiosList().some((r) => !ratioOk(r))) return "Ratios should look like 16x9, 16x10 or landscape"
    const sd = String(seed).trim()
    if (effectiveSort === "random" && sd && !/^[A-Za-z0-9]{6}$/.test(sd)) return "Seed should be 6 letters or numbers"
    return ""
  }
  function urlFor(p) {
    const sort = effectiveSort
    const params = ["categories=" + categories, "purity=" + purity, "page=" + p, "sorting=" + encodeURIComponent(sort), "order=" + encodeURIComponent(order)]
    if (query) params.push("q=" + encodeURIComponent(query))
    if (sort === "toplist") params.push("topRange=" + encodeURIComponent(topRange))
    const min = String(atleast).trim().toLowerCase(), exact = resolutionsList()
    if (resMode === "atleast" && min) params.push("atleast=" + encodeURIComponent(min))
    else if (resMode === "exact" && exact.length) params.push("resolutions=" + exact.map(encodeURIComponent).join(","))
    const ratio = ratiosList()
    if (ratio.length) params.push("ratios=" + ratio.map(encodeURIComponent).join(","))
    if (colors) params.push("colors=" + encodeURIComponent(colors))
    if (sort === "random") {
      const sd = String(seed).trim() || (p > 1 ? _metaSeed : "")
      if (sd) params.push("seed=" + encodeURIComponent(sd))
    }
    return endpoint + "?" + params.join("&")
  }

  function search(q) {
    query = String(q ?? "").trim()
    matches.clear(); page = 0; lastPage = 0; total = 0
    error = ""; _metaSeed = ""
    load(1, false)
  }
  function more() {
    if (loading || error || !page || page >= lastPage) return
    load(page + 1, true)
  }
  function load(p, append) {
    const id = ++_seq
    if (_req) { try { _req.abort() } catch (e) {} }
    const bad = check()
    if (bad) {
      _req = null; loading = false; error = bad
      if (!append) matches.clear()
      return
    }
    const x = _req = new XMLHttpRequest()
    loading = true
    x.onreadystatechange = () => {
      if (id !== _seq || x.readyState !== XMLHttpRequest.DONE) return
      root._req = null
      root.loading = false
      if (x.status !== 200) {
        let msg = ""
        try { msg = String(JSON.parse(x.responseText)?.error ?? "") } catch (_) {}
        root.error = x.status === 0 ? "Couldn't reach Wallhaven"
          : x.status === 401 || x.status === 403 ? "Wallhaven refused the API key. Check ~/.config/akari/wallhaven.key"
          : x.status === 429 ? "Wallhaven is asking to slow down. Try again in a minute."
          : msg ? "Wallhaven: " + msg : "Wallhaven answered with error " + x.status
        if (!append) matches.clear()
        return
      }
      let data
      try { data = JSON.parse(x.responseText) } catch (e) { root.error = "Couldn't read Wallhaven's answer"; if (!append) matches.clear(); return }
      if (!append) matches.clear()
      for (const it of (Array.isArray(data.data) ? data.data : []))
        matches.append({
          wid: it.id,
          path: it.path,
          thumb: it.thumbs?.large ?? it.thumbs?.original ?? it.thumbs?.small ?? "",
          resolution: it.resolution ?? ((it.dimension_x ?? "?") + "x" + (it.dimension_y ?? "?"))
        })
      root._metaSeed = String(data.meta?.seed ?? "")
      root.page = data.meta?.current_page ?? p
      root.lastPage = data.meta?.last_page ?? root.page
      root.total = data.meta?.total ?? matches.count
    }
    x.open("GET", urlFor(p))
    if (apiKey) x.setRequestHeader("X-API-Key", apiKey)
    x.send()
  }

  function saveKey(v) {
    const k = String(v ?? "").trim()
    apiKey = k
    keyNote = ""
    keySave.value = k ? k + "\n" : ""
    keySave.stdinEnabled = true
    keySave.running = true
  }
  FileView {
    id: keyFile
    path: Cfg.dir + "/wallhaven.key"
    printErrors: false
    watchChanges: true
    onFileChanged: reload()
    onLoaded: root.apiKey = text().trim()
    onLoadFailed: root.apiKey = ""
  }
  Process {
    id: keySave
    property string value: ""
    command: ["sh", "-c", "umask 077; mkdir -p \"$(dirname \"$1\")\"; cat > \"$1\"", "sh", Cfg.dir + "/wallhaven.key"]
    stdinEnabled: true
    onStarted: { write(value); stdinEnabled = false }
    onExited: (code) => { if (code !== 0) root.keyNote = "Couldn't save the API key" }
  }
  FileView {
    id: filterFile
    path: Cfg.dir + "/wallhaven.json"
    printErrors: false
    onLoaded: { root.loadFilters(text()); root._filtersLoaded = true }
    onLoadFailed: root._filtersLoaded = true
  }
  Timer {
    id: filterSave; interval: 300
    onTriggered: {
      if (filterWrite.running) { filterSave.restart(); return }
      filterWrite.value = root.filterState
      filterWrite.stdinEnabled = true
      filterWrite.running = true
    }
  }
  Process {
    id: filterWrite
    property string value: ""
    command: ["sh", "-c", "umask 077; mkdir -p \"$(dirname \"$1\")\"; cat > \"$1\"", "sh", Cfg.dir + "/wallhaven.json"]
    stdinEnabled: true
    onStarted: { write(value); stdinEnabled = false }
  }

  // Save the full picture next to the other wallpapers, and hand back its path once it is whole.
  function download(item, done, fail) {
    if (!item || !item.path || savingId) return false
    const raw = String(item.path), ext = (/\.(jpe?g|png|webp)(?:$|\?)/i.exec(raw)?.[1] ?? "jpg").toLowerCase()
    let name = raw.split("/").pop().split("?")[0]
    if (!/^[A-Za-z0-9._-]+$/.test(name) || !/\.(jpe?g|png|webp)$/i.test(name))
      name = "wallhaven-" + String(item.id ?? Date.now()).replace(/[^A-Za-z0-9]/g, "") + "." + ext
    const dest = Walls.dir + "/" + name
    savingId = String(item.id ?? "")
    savedPath = ""
    _done = done; _fail = fail
    dl.src = raw
    dl.dest = dest
    dl.running = true
    return true
  }
  // The caller went away while a download was running: let it finish, but call nothing back.
  function detach() { _done = null; _fail = null }

  ListModel { id: matches }

  Process {
    id: dl
    property string src: ""
    property string dest: ""
    command: ["sh", "-c", "mkdir -p \"$(dirname \"$2\")\" && { [ -s \"$2\" ] || { t=\"$2.part\"; curl -fsSL --retry 2 --retry-delay 1 --connect-timeout 15 --max-time 120 -o \"$t\" \"$1\" && mv -f \"$t\" \"$2\" || { rm -f \"$t\"; exit 1; }; }; }", "sh", src, dest]
    onExited: (code) => {
      const path = dl.dest, done = root._done, fail = root._fail
      root._done = null; root._fail = null
      root.savingId = ""
      dl.src = ""; dl.dest = ""
      if (code === 0) { root.savedPath = path; if (done) done(path) }
      else if (fail) fail("Couldn't download that wallpaper")
    }
  }
}
