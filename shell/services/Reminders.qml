pragma Singleton
import QtQuick
import Quickshell
import qs.core

// Reminders made from the launcher ("tea in 10 min", "call mum at 18:30").
// Saved in settings.json through Cfg; one 1-second timer is only armed while something is waiting.
Singleton {
  id: root
  readonly property var all: (Cfg.o.reminders ?? []).filter((x) => x && typeof x.at === "number" && typeof x.text === "string")
  readonly property var sorted: all.slice().sort((a, b) => a.at - b.at)
  readonly property var next: sorted.length ? sorted[0] : null

  function clean(s) {
    const t = String(s ?? "").trim().replace(/^(?:please\s+)?remind me(?:\s+to)?\s+/i, "").trim()
    return t.length > 160 ? t.slice(0, 160) : t
  }
  function duration(spec) {
    const re = /(\d+)\s*(hours?|hrs?|hr|h|minutes?|mins?|min|m)\b/gi
    let ms = 0, m
    while ((m = re.exec(spec))) {
      const n = Number(m[1])
      if (!Number.isFinite(n) || n <= 0) return 0
      ms += /^h/i.test(m[2]) ? n * 3600000 : n * 60000
    }
    if (!ms) return 0
    const rest = spec.replace(/(\d+)\s*(hours?|hrs?|hr|h|minutes?|mins?|min|m)\b/gi, "").replace(/\band\b/gi, "").replace(/[\s,]+/g, "")
    return rest ? 0 : ms
  }
  // Returns { text, at, when } only for a clearly worded time, otherwise null.
  function parse(q) {
    const s = String(q ?? "").trim()
    if (!s) return null
    let m = /^(.+)\s+in\s+(.+)$/i.exec(s)
    if (m) {
      const text = clean(m[1]), ms = duration(m[2].trim())
      if (text && ms) {
        const at = Date.now() + ms
        return { text: text, at: at, when: stamp(at) }
      }
    }
    m = /^(.+)\s+at\s+(\d{1,2})(?::(\d{2}))?\s*(am|pm)?$/i.exec(s)
    if (m) {
      const hasColon = m[3] !== undefined, ap = m[4]
      if (!hasColon && !ap) return null
      let h = Number(m[2]), min = hasColon ? Number(m[3]) : 0
      if (min > 59) return null
      if (ap) {
        if (h < 1 || h > 12) return null
        h = h % 12 + (/^p/i.test(ap) ? 12 : 0)
      } else if (h > 23) return null
      const text = clean(m[1])
      if (!text) return null
      const now = new Date(), d = new Date(now.getFullYear(), now.getMonth(), now.getDate(), h, min, 0, 0)
      if (d.getTime() <= now.getTime()) d.setDate(d.getDate() + 1)
      const at = d.getTime()
      return { text: text, at: at, when: stamp(at) }
    }
    return null
  }
  function stamp(at) {
    const d = new Date(at), now = new Date()
    const hm = Qt.formatDateTime(d, "HH:mm")
    const start = (x) => new Date(x.getFullYear(), x.getMonth(), x.getDate()).getTime()
    const days = Math.round((start(d) - start(now)) / 86400000)
    if (days === 0) return hm
    if (days === 1) return "Tomorrow " + hm
    return Qt.formatDateTime(d, "ddd HH:mm")
  }
  function add(text, at) {
    const t = clean(text)
    if (!t || !(at > 0)) return null
    const item = { id: Date.now().toString(36) + Math.random().toString(36).slice(2, 6), text: t, at: at }
    Cfg.set("reminders", all.concat([item]))
    return item
  }
  function remove(id) { Cfg.set("reminders", all.filter((x) => x.id !== id)) }
  function fire() {
    const now = Date.now(), due = all.filter((x) => x.at <= now)
    if (!due.length) return
    for (const r of due) Quickshell.execDetached(["notify-send", "-a", "Reminders", "-u", "critical", "-t", "0", "Reminder", r.text])
    Cfg.set("reminders", all.filter((x) => x.at > now))
  }
  function schedule() {
    tick.stop()
    const r = next
    if (!r) return
    const ms = r.at - Date.now()
    if (ms <= 0) {
      // Give the notification server a moment to come up when a missed one is found at login.
      tick.interval = 350
      tick.start()
      return
    }
    tick.interval = Math.min(ms, 2147483647)
    tick.start()
  }
  Connections { target: Cfg; function onChanged(k) { if (!k || k === "reminders") root.schedule() } }
  Component.onCompleted: schedule()
  Timer { id: tick; repeat: false; onTriggered: { root.fire(); root.schedule() } }
}
