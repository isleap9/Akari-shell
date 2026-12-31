pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Searches wallhaven.cc (safe-for-work only, no account) and downloads a chosen picture into the wallpaper folder.
Singleton {
  id: root
  readonly property string endpoint: "https://wallhaven.cc/api/v1/search"
  property string query: ""
  property int page: 0
  property int lastPage: 0
  property int total: 0
  property bool loading: false
  property string error: ""
  property string savingId: ""
  property int _seq: 0
  property var _req: null
  property var _done: null
  property var _fail: null
  readonly property int count: matches.count
  readonly property var items: matches      // ListModel for the grid; rows keep their place when more load
  function itemAt(i) {
    if (i < 0 || i >= matches.count) return null
    const m = matches.get(i)
    return { id: m.wid, path: m.path, thumb: m.thumb, resolution: m.resolution }
  }
  function search(q) {
    query = String(q ?? "").trim()
    matches.clear(); page = 0; lastPage = 0; total = 0
    error = ""
    load(1, false)
  }
  function more() {
    if (loading || error || !page || page >= lastPage) return
    load(page + 1, true)
  }
  function load(p, append) {
    const id = ++_seq
    if (_req) { try { _req.abort() } catch (e) {} }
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
      root.page = data.meta?.current_page ?? p
      root.lastPage = data.meta?.last_page ?? root.page
      root.total = data.meta?.total ?? matches.count
    }
    const q = root.query
    const url = root.endpoint + "?categories=111&purity=100&atleast=1920x1080&page=" + p + "&order=desc"
      + (q ? "&q=" + encodeURIComponent(q) + "&sorting=relevance" : "&sorting=toplist&topRange=1M")
    x.open("GET", url)
    x.send()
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
      if (code === 0) { if (done) done(path) }
      else if (fail) fail("Couldn't download that wallpaper")
    }
  }
}
