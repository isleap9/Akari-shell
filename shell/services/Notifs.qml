pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Services.Notifications
import qs.core

Singleton {
  id: root
  readonly property var all: server.trackedNotifications.values
  readonly property int count: all.length
  // Waiting ones, one group per app, newest first: [{ app, list }]
  readonly property var groups: {
    const by = new Map()
    for (const n of all.slice().reverse()) { const k = root.named(n); if (!by.has(k)) by.set(k, []); by.get(k).push(n) }
    return [...by].map(([app, list]) => ({ app: app, list: list }))
  }
  property var popups: []
  // When each waiting notification came, so its card can show its real age.
  property var arrived: []         // [{ n, at }]
  function stamp(n) {
    if (!n || arrived.some((x) => x.n === n)) return
    arrived = arrived.concat([{ n: n, at: Date.now() }]).slice(-200)
  }
  function at(n) { return arrived.find((x) => x.n === n)?.at ?? Date.now() }
  // Text from notifications: tags gone, then entities decoded once.
  function plain(s) {
    const named = { nbsp: " ", quot: '"', apos: "'", lt: "<", gt: ">", amp: "&" }
    const code = (n) => n >= 0 && n <= 0x10ffff ? String.fromCodePoint(n) : ""
    return String(s ?? "").replace(/<[^>]*>/g, "")
      .replace(/&(#x[0-9a-f]+|#\d+|[a-z]+);/gi, (m, e) => {
        if (e[0] === "#") {
          const n = e[1] === "x" || e[1] === "X" ? parseInt(e.slice(2), 16) : Number(e.slice(1))
          return code(n)
        }
        return named[e.toLowerCase()] ?? m
      })
  }
  // What an app may do: "" the usual, "quiet" no popups, "off" nothing at all, "always" popups even when it should be quiet.
  function named(n) { return n?.appName || "Other" }
  function mode(app) { const m = Cfg.o.notif.apps[app]; return m === "quiet" || m === "off" || m === "always" ? m : "" }
  function tune(app, to) {
    const next = Object.assign({}, Cfg.o.notif.apps)
    if (to) next[app] = to; else delete next[app]
    Cfg.set("notif.apps", next)
    if (to === "quiet" || to === "off") popups = popups.filter((n) => named(n) !== app)
  }
  // Every app there is something to choose for: the ones that sent something, as far as it is remembered.
  property var met: []             // since the shell started, also without a history
  readonly property var apps: all.map(named).concat(past.map((d) => d.app || "Other"), met, Object.keys(Cfg.o.notif.apps)).filter((a, i, l) => l.indexOf(a) === i).sort((a, b) => a.localeCompare(b))
  // The verification code in a notification, or "". It has to look like one and stand close to a word that says so.
  function code(n) {
    const words = plain((n?.summary ?? "") + " \n " + (n?.body ?? "")).split(/\s+/).map((w) => w.replace(/^[^A-Za-z0-9]+|[^A-Za-z0-9]+$/g, ""))
    const says = (w) => /^(code|codes|otp|passcode|pin|2fa|verification|codice|verifica|código|codigo|kod|bestätigungscode|sicherheitscode)$/i.test(w)
    const not = (w) => /^(error|exit|status|zip|postal|area|source|promo|discount|order|errore|sconto|ordine)$/i.test(w)
    let best = "", far = 9
    words.forEach((w, i) => {
      if (!says(w) || not(words[i - 1] ?? "")) return
      words.forEach((v, j) => {
        const two = /^\d{3}$/.test(v) && /^\d{3}$/.test(words[j + 1] ?? "") ? v + words[j + 1] : ""
        const c = two || (/^(?:[A-Z]-)?\d{4,8}$|^\d{3}-\d{3}$/.test(v) ? v.replace(/^[A-Z]-|-/g, "") : /^[A-Z0-9]{6,8}$/.test(v) && /\d/.test(v) && /[A-Z]/.test(v) ? v : "")
        if (!c || /^(19|20)\d\d$/.test(c) || not(words[j - 1] ?? "")) return
        if (Math.abs(i - j) < far) { far = Math.abs(i - j); best = c }
      })
    })
    return best
  }
  // Codes stay out of the clipboard history.
  function copyCode(c) { Quickshell.execDetached(["sh", "-c", "printf %s \"$1\" | wl-copy --sensitive 2>/dev/null || printf %s \"$1\" | wl-copy", "sh", c]) }
  property bool listed: false      // quick settings is open and already shows them
  property string on: ""        // the screen in use when the first popup came; the rest join it there
  function hide(n) { popups = popups.filter((x) => x !== n) }
  function clear() { popups = []; for (const n of all.slice()) n.dismiss() }

  // Bars that are free to show popups. While there is one, Toasts.qml stays away.
  property var hosts: []
  readonly property bool inIsland: hosts.length > 0
  function claim(name, yes) { hosts = hosts.filter((h) => h !== name).concat(yes ? [name] : []) }

  // Everything that came in, as plain text: [{ app, title, body, at }], newest first.
  property var past: []
  readonly property string file: (Quickshell.env("XDG_STATE_HOME") || Cfg.home + "/.local/state") + "/akari/notifications.json"
  function forget() { past = []; store.restart() }
  function remember(n) { if (!Cfg.o.notif.history || n.transient) return; past = [{ app: n.appName, title: n.summary, body: root.plain(n.body).slice(0, 300), at: Date.now() }].concat(past).slice(0, 80); store.restart() }
  Timer { id: store; interval: 1500; onTriggered: { log.setText(JSON.stringify(root.past)) } }
  Process { running: true; command: ["sh", "-c", "umask 077; mkdir -p \"$(dirname \"$1\")\"; [ -e \"$1\" ] || echo '[]' > \"$1\"", "sh", root.file]; onExited: log.path = root.file }
  FileView { id: log; printErrors: false; onLoaded: { try { if (!root.past.length) root.past = JSON.parse(text()) } catch (e) {} } }

  NotificationServer {
    id: server
    keepOnReload: true; actionsSupported: true; bodySupported: true; imageSupported: true; persistenceSupported: true
    onNotification: (n) => {
      const app = root.named(n), mode = root.mode(app)
      if (!root.met.includes(app)) root.met = root.met.concat([app])
      if (mode === "off" && !n.lastGeneration) return      // not tracked, so the server lets go of it
      n.tracked = true
      root.stamp(n)
      if (!n.lastGeneration) root.remember(n)
      const critical = n.urgency === NotificationUrgency.Critical, full = Hyprland.focusedWorkspace?.hasFullscreen ?? false
      if (mode === "quiet" || mode === "off") return
      if (!critical && mode !== "always" && (Cfg.o.notif.dnd || Sys.game || (Cfg.o.notif.fullscreen && full))) return
      if (root.listed) return
      if (!root.popups.length) root.on = Hyprland.focusedMonitor?.name ?? ""
      root.popups = [n].concat(root.popups).slice(0, Cfg.o.notif.max)
      n.closed.connect(() => root.hide(n))
    }
  }
}
