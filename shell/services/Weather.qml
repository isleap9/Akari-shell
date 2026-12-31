pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Weather from open-meteo.com (free, no account). The place is what you typed, or your time zone's city.
Singleton {
  id: root
  readonly property var c: Cfg.o.weather
  readonly property string api: "https://api.open-meteo.com"
  readonly property string geo: "https://geocoding-api.open-meteo.com"
  property string zone: ""
  readonly property string wanted: c.place.trim() || zone.split("/").pop().replace(/_/g, " ")
  property string place: ""
  property var now: null          // { t, feels, wet, wind, code, day }
  property var hours: []          // [{ h, t, code, day, rain }]
  property var days: []           // [{ d, hi, lo, code, rain, rise, set }]
  property string error: ""
  readonly property bool ok: c.on && now !== null
  readonly property string unit: c.unit === "f" ? "°F" : "°C"
  readonly property string icon: ok ? iconFor(now.code, now.day) : "cloud"
  readonly property string text: ok ? words(now.code) : ""

  function iconFor(c, day) {
    if (c === 0) return day ? "clear_day" : "clear_night"
    if (c <= 2) return day ? "partly_cloudy_day" : "partly_cloudy_night"
    if (c === 3) return "cloud"
    if (c <= 48) return "foggy"
    if (c <= 67 || (c >= 80 && c <= 82)) return "rainy"
    if (c <= 77 || c === 85 || c === 86) return "weather_snowy"
    return "thunderstorm"
  }
  function words(c) {
    return c === 0 ? "Clear" : c <= 2 ? "Partly cloudy" : c === 3 ? "Cloudy" : c <= 48 ? "Fog" : c <= 57 ? "Drizzle" : c <= 67 ? "Rain" : c <= 77 ? "Snow" : c <= 82 ? "Showers" : c <= 86 ? "Snow showers" : "Thunderstorm"
  }
  function get(url, then) {
    const x = new XMLHttpRequest()
    x.onreadystatechange = () => {
      if (x.readyState !== XMLHttpRequest.DONE) return
      try { if (x.status !== 200) throw x.status; const data = JSON.parse(x.responseText); root.error = ""; then(data) }
      catch (e) { root.error = "Couldn't get the weather"; again.restart() }
    }
    x.open("GET", url); x.send()
  }
  function refresh() {
    if (!c.on || !wanted || !Cfg.ready) return
    get(geo + "/v1/search?count=1&name=" + encodeURIComponent(wanted), (g) => {
      const p = g.results?.[0]
      if (!p) { root.now = null; root.error = "No place called " + root.wanted; return }
      root.place = p.name
      get(api + "/v1/forecast?latitude=" + p.latitude + "&longitude=" + p.longitude + "&timezone=auto&forecast_days=7"
        + "&current=temperature_2m,apparent_temperature,relative_humidity_2m,wind_speed_10m,weather_code,is_day&hourly=temperature_2m,weather_code,is_day,precipitation_probability&daily=sunrise,sunset,weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max"
        + (c.unit === "f" ? "&temperature_unit=fahrenheit&wind_speed_unit=mph" : ""), (w) => {
        const r = Math.round, u = w.current, h = w.hourly, d = w.daily
        const from = Math.max(0, h.time.findIndex((t) => t >= u.time.slice(0, 13)))
        root.hours = h.time.slice(from, from + 24).map((t, i) => ({ h: t.slice(11, 16), t: r(h.temperature_2m[from + i]), code: h.weather_code[from + i], day: !!h.is_day[from + i], rain: h.precipitation_probability[from + i] ?? 0 }))
        root.days = d.time.map((t, i) => ({ d: t, rise: (d.sunrise?.[i] ?? "").slice(11, 16), set: (d.sunset?.[i] ?? "").slice(11, 16), hi: r(d.temperature_2m_max[i]), lo: r(d.temperature_2m_min[i]), code: d.weather_code[i], rain: d.precipitation_probability_max[i] ?? 0 }))
        root.now = { t: r(u.temperature_2m), feels: r(u.apparent_temperature), wet: u.relative_humidity_2m, wind: r(u.wind_speed_10m), code: u.weather_code, day: !!u.is_day }
      })
    })
  }
  readonly property string key: [c.on, c.unit, wanted, Cfg.ready].join()
  onKeyChanged: soon.restart()
  Timer { id: soon; interval: 800; onTriggered: root.refresh() }
  Timer { id: again; interval: 120000; onTriggered: root.refresh() }
  Timer { interval: 1800000; repeat: true; running: root.c.on; onTriggered: root.refresh() }
  Process { running: true; command: ["sh", "-c", "timedatectl show -p Timezone --value 2>/dev/null || readlink /etc/localtime | sed 's|.*zoneinfo/||'"]; stdout: StdioCollector { onStreamFinished: root.zone = text.trim() } }
}
