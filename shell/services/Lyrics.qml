pragma Singleton
import QtQuick
import Quickshell
import qs.core

// Synced lyrics from lrclib.net. Only asks while the Media tab is open.
Singleton {
  id: root
  property int wants: 0
  readonly property bool wanted: wants > 0
  readonly property string api: "https://lrclib.net"
  readonly property var p: Media.player
  readonly property string track: p?.trackTitle ? p.trackArtist + "\n" + p.trackTitle : ""
  property string loaded: ""
  property var lines: []          // [{ i: number, t: seconds, s: text }]
  property string state: ""       // loading, none, or empty when there are lines
  readonly property int at: { let i = -1; const now = (p?.position ?? 0) + 0.25; for (let k = 0; k < lines.length && lines[k].t <= now; k++) i = k; return i }
  onTrackChanged: load()
  onWantedChanged: load()
  function params() {
    return "artist_name=" + encodeURIComponent(p?.trackArtist ?? "")
      + "&track_name=" + encodeURIComponent(p?.trackTitle ?? "")
      + "&album_name=" + encodeURIComponent(p?.trackAlbum ?? "")
      + "&duration=" + Math.round(p?.length || 0)
  }
  function parse(lyrics) {
    const out = []
    for (const l of String(lyrics ?? "").split(/\r?\n/)) {
      const m = l.match(/^\[(\d+):(\d+(?:\.\d+)?)\]\s*(.*)$/)
      if (m) out.push({ i: out.length, t: +m[1] * 60 + +m[2], s: m[3] || "♪" })
    }
    return out
  }
  function load() {
    if (!wanted || !Cfg.o.media.lyrics || !track || track === loaded) return
    retry.stop()
    const mine = loaded = track
    lines = []; state = "loading"
    ask("/api/get?" + params(), mine, true)
  }
  function ask(path, mine, exact) {
    const x = new XMLHttpRequest()
    x.onreadystatechange = () => {
      if (x.readyState !== XMLHttpRequest.DONE || mine !== root.loaded) return
      if (x.status === 200) {
        let data
        try { data = JSON.parse(x.responseText) } catch (e) { root.state = "none"; return }
        const lyrics = exact ? data.syncedLyrics
          : Array.isArray(data) ? (data.find((r) => r.syncedLyrics)?.syncedLyrics ?? "") : ""
        const out = root.parse(lyrics)
        if (out.length) { root.lines = out; root.state = ""; return }
        if (exact) { root.ask("/api/search?" + root.params(), mine, false); return }
        root.state = "none"
      } else if (exact && x.status === 404) {
        root.ask("/api/search?" + root.params(), mine, false)
      } else if (!exact && x.status === 404) {
        root.state = "none"
      } else {
        root.state = "none"
        retry.restart()
      }
    }
    x.open("GET", api + path)
    x.setRequestHeader("Lrclib-Client", "akari-shell")
    x.send()
  }
  Timer {
    id: retry
    interval: 15000
    onTriggered: {
      if (!root.wanted || !Cfg.o.media.lyrics || !root.track) return
      root.loaded = ""
      root.load()
    }
  }
}
