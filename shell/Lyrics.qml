pragma Singleton
import QtQuick
import Quickshell

// Synced lyrics from lrclib.net. Only asks while the Media tab is open.
Singleton {
  id: root
  property int wants: 0
  readonly property bool wanted: wants > 0
  readonly property string api: "https://lrclib.net"
  readonly property var p: Media.player
  readonly property string track: p?.trackTitle ? p.trackArtist + "\n" + p.trackTitle : ""
  property string loaded: ""
  property var lines: []          // [{ t: seconds, s: text }]
  property string state: ""       // loading, none, or empty when there are lines
  readonly property int at: { let i = -1; const now = (p?.position ?? 0) + 0.25; for (let k = 0; k < lines.length && lines[k].t <= now; k++) i = k; return i }
  onTrackChanged: load()
  onWantedChanged: load()
  function load() {
    if (!wanted || !Cfg.o.media.lyrics || !track || track === loaded) return
    const mine = loaded = track
    lines = []; state = "loading"
    const q = "/api/get?artist_name=" + encodeURIComponent(p.trackArtist) + "&track_name=" + encodeURIComponent(p.trackTitle) + "&album_name=" + encodeURIComponent(p.trackAlbum ?? "") + "&duration=" + Math.round(p.length || 0)
    const x = new XMLHttpRequest()
    x.onreadystatechange = () => {
      if (x.readyState !== XMLHttpRequest.DONE || mine !== root.loaded) return
      try {
        const out = []
        for (const l of (JSON.parse(x.responseText).syncedLyrics ?? "").split(/\r?\n/)) { const m = l.match(/^\[(\d+):(\d+(?:\.\d+)?)\]\s*(.*)$/); if (m) out.push({ t: +m[1] * 60 + +m[2], s: m[3] || "♪" }) }
        root.lines = out; root.state = out.length ? "" : "none"
      } catch (e) { root.state = "none"; if (x.status !== 404 && x.status !== 200) root.loaded = "" }
    }
    x.open("GET", api + q); x.setRequestHeader("Lrclib-Client", "isleap-shell"); x.send()
  }
}
