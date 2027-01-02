pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Websites as apps: each is a launcher entry that opens a site in a window of its own, without tabs or an address bar.
// The entries in ~/.local/share/applications are all there is (web.sh writes them), so a reset keeps them, like saved looks.
// Nothing here runs until the settings ask for it.
Singleton {
  id: root
  property var all: []                 // { id, name, url, icon, class, browser, profile, picture }
  property var fetching: []            // the ids that are getting their icon
  property var bare: []                // the ids nothing could be found for
  property bool listed: false

  // ---- browsers ----
  // Only these have such a window (Chromium's --app). Their desktop entry: [how their window classes start, where their profiles are].
  // Firefox keeps its address bar in the one it has, and Opera opens its usual window.
  readonly property var known: ({
    "google-chrome": ["chrome", "google-chrome"], "google-chrome-beta": ["chrome", "google-chrome-beta"], "google-chrome-unstable": ["chrome", "google-chrome-unstable"],
    "chromium": ["chrome", "chromium"], "brave-browser": ["brave", "BraveSoftware/Brave-Browser"], "microsoft-edge": ["msedge", "microsoft-edge"],
    "vivaldi-stable": ["vivaldi", "vivaldi"], "helium": ["chrome", "net.imput.helium"]
  })
  readonly property var browsers: DesktopEntries.applications.values.filter((e) => known[e.id] && e.command.length).map((e) => [e.id, e.name]).sort((a, b) => a[1].localeCompare(b[1]))
  property string usual: ""            // the default browser's desktop entry
  // Some browsers bring a second entry under another name.
  readonly property string standard: ({ "com.google.Chrome": "google-chrome", "com.microsoft.Edge": "microsoft-edge" })[usual] ?? usual
  readonly property bool able: has(standard)
  readonly property string best: able ? standard : browsers[0]?.[0] ?? ""
  function has(b) { return browsers.some((x) => x[0] === b) }
  function called(b) { return DesktopEntries.applications.values.length ? DesktopEntries.byId(b)?.name ?? b : b }
  property var people: ({})            // by browser: { last, all: [[folder, name], ...] }
  function profiles(b) { return people[b]?.all ?? [] }

  // ---- addresses ----
  // What was typed as a full address, or null. Only the web: no files, scripts or passwords.
  function address(text) {
    const typed = text.trim(), full = /^[a-z][a-z0-9+.-]*:\/\//i.test(typed)
    let u
    try { u = new URL(full ? typed : (/^(localhost|[\d.]+|\[[^\]]*\])([:\/]|$)/i.test(typed) ? "http://" : "https://") + typed).href } catch (e) { return null }
    const m = u.match(/^https?:\/\/([^\/?#@]+)([^?#]*)/)
    if (!m || /[\s"<>\\^`{|}]/.test(u) || (!full && !/[.:]|^localhost$/.test(m[1]))) return null
    return { url: u, host: m[1], where: m[1].replace(/:\d+$/, "") + "_" + (m[2] || "/") }
  }
  // The class Chromium gives the window: the address without port, question and anchor, then the profile.
  function classOf(at, browser, profile) { return (known[browser][0] + "-" + at.where + "-" + profile).replace(/[\/:*?"<>|\\ ]/g, "_") }
  // Why a site can't be saved like this, or "".
  function wrong(s) {
    const at = address(s.url)
    if (!s.name.trim()) return "It needs a name"
    if (!at) return "That isn't the address of a website"
    if (!best) return "None of your browsers can do this"
    const d = settled(s), twin = all.find((x) => x.id !== s.id && x.class === classOf(at, d.browser, d.profile))
    return twin ? twin.name + " has this address already" : ""
  }
  // A browser that is gone gives way to one that is there.
  function settled(s) { const b = has(s.browser) ? s.browser : best; return { browser: b, profile: b === s.browser && s.profile ? s.profile : people[b]?.last ?? "Default" } }

  // ---- add, change, remove ----
  function add(name, url) {
    const s = { id: "", name: name, url: url, icon: "", browser: "", profile: "", picture: "" }
    if (wrong(s)) return ""
    const base = "akari-site-" + (name.toLowerCase().normalize("NFD").replace(/[^a-z0-9]+/g, "-").replace(/^-|-$/g, "").slice(0, 30).replace(/-$/, "") || "app")
    s.id = base
    for (let i = 2; all.some((x) => x.id === s.id) || DesktopEntries.byId(s.id); i++) s.id = base + "-" + i
    write(s); dress(s.id)
    return s.id
  }
  function edit(id, what) {
    const was = all.find((x) => x.id === id), s = Object.assign({}, was, what)
    if (!was || wrong(s)) return
    const now = write(s)
    if (now.class !== was.class) retie(was.class, now.class)
    if (now.picture !== was.picture || (!now.picture && now.url !== was.url)) dress(id)
  }
  function write(s) {
    const at = address(s.url), now = Object.assign({}, s, settled(s), { url: at.url, name: s.name.trim().replace(/\s+/g, " ") })
    now.class = classOf(at, now.browser, now.profile)
    all = all.filter((x) => x.id !== s.id).concat([now]).sort(order)
    run(["save", s.id, JSON.stringify({ name: now.name, url: now.url, host: at.host, exec: DesktopEntries.byId(now.browser).command[0], class: now.class, browser: now.browser, profile: now.profile, picture: now.picture, ink: "#" + Sys.hex(Theme.all.onPrimaryContainer), paper: "#" + Sys.hex(Theme.all.primaryContainer) })])
    return now
  }
  function order(a, b) { return a.name.localeCompare(b.name) || a.id.localeCompare(b.id) }
  // Its rules per app follow when the class changes, and go when the site does.
  function retie(from, to) {
    if (!HyprConf.appRules.some((r) => r.c.includes(from))) return
    Cfg.set("win.rules", HyprConf.appRules.map((r) => r.c.includes(from) ? Object.assign({}, r, { c: r.c.map((c) => c === from ? to : c) }) : r))
  }
  function remove(id) {
    const s = all.find((x) => x.id === id), without = (key, keep) => { const l = Cfg.get(key), n = l.filter(keep); if (n.length !== l.length) Cfg.set(key, n) }
    if (!s) return
    without("dock.pinned", (x) => x !== id); without("launcher.hidden", (x) => x !== id)
    without("keys", (k) => !mine(k, id)); without("win.rules", (r) => !(Array.isArray(r?.c) && r.c.includes(s.class)))
    if (id in Cfg.o.used) { const u = Object.assign({}, Cfg.o.used); delete u[id]; Cfg.set("used", u) }
    all = all.filter((x) => x.id !== id)
    run(["remove", id])
  }
  function open(id) { Sys.sh("gtk-launch " + Sys.q(id)) }

  // ---- its shortcut, one of the keybinds ----
  function mine(k, id) { return k.a === "custom" && k.c === "gtk-launch " + id }
  function keyOf(id) { return Cfg.o.keys.find((k) => mine(k, id))?.k ?? "" }
  function setKey(id, text) {
    const k = text.toUpperCase().split(/[\s+]+/).filter((x) => x).join(" + "), had = Cfg.o.keys.some((x) => mine(x, id))
    Cfg.set("keys", !k ? Cfg.o.keys.filter((x) => !mine(x, id)) : had ? Cfg.o.keys.map((x) => mine(x, id) ? Object.assign({}, x, { k: k }) : x) : Cfg.o.keys.concat([{ k: k, a: "custom", c: "gtk-launch " + id }]))
  }
  function clash(id) { const flat = (k) => k.replace(/\s/g, ""), k = flat(keyOf(id)); return !!k && Cfg.o.keys.some((x) => !mine(x, id) && flat(x.k) === k) }

  // ---- the files ----
  readonly property string tool: Quickshell.shellDir + "/services/web.sh"
  function look() { list(); usualP.running = true; peopleP.running = true }
  function list() { if (listP.running) listP.again = true; else listP.running = true }
  property var jobs: []
  function run(args) { jobs = jobs.concat([args]); next() }
  function next() { if (job.running || !jobs.length) return; job.command = [tool].concat(jobs[0]); jobs = jobs.slice(1); job.running = true }
  Process {
    id: job
    onExited: (code) => {
      if (code) Sys.sh("notify-send -a Akari \"Couldn't change the app\" \"Its file in ~/.local/share/applications can't be written\"")
      if (root.jobs.length) root.next(); else root.list()
      root.more()
    }
  }
  // Icons take longer, so they have a line of their own. One waits until its entry is there.
  function dress(id) { bare = bare.filter((x) => x !== id); fetching = fetching.filter((x) => x !== id || x === fetch.id).concat([id]); more() }
  function more() { if (fetch.running || job.running || jobs.length || !fetching.length) return; fetch.id = fetching[0]; fetch.command = [tool, "icon", fetch.id]; fetch.running = true }
  Process {
    id: fetch
    property string id: ""
    onExited: (code) => {
      const i = root.fetching.indexOf(fetch.id), again = root.fetching.indexOf(fetch.id, i + 1) >= 0
      root.fetching = root.fetching.filter((x, k) => k !== i)
      if (code && !again && root.all.some((x) => x.id === fetch.id)) root.bare = root.bare.concat([fetch.id])
      fetch.id = ""
      root.list(); root.more()
    }
  }
  Process {
    id: listP
    property bool again: false          // something changed while it was reading
    running: true
    onExited: if (again) { again = false; running = true }
    command: [root.tool, "list"]
    // While something is still being written, what is here is newer.
    stdout: StdioCollector { onStreamFinished: { if (!root.jobs.length && !job.running && !listP.again) try { root.all = JSON.parse(text).sort(root.order); root.listed = true } catch (e) { console.warn("Can't read the websites:", e) } } }
  }
  Process { id: usualP; running: true; command: ["xdg-settings", "get", "default-web-browser"]; stdout: StdioCollector { onStreamFinished: root.usual = text.trim().replace(/\.desktop$/, "") } }
  Process {
    id: peopleP
    running: true
    command: ["sh", "-c", 'while [ $# -gt 1 ]; do [ -f "$2" ] && jq -c --arg b "$1" \'{b: $b, last: (.profile.last_used // "" | if . == "" then "Default" else . end), all: [.profile.info_cache // {} | to_entries[] | [.key, (.value.name // .key)]]}\' "$2"; shift 2; done', "sh"].concat(...Object.keys(root.known).map((b) => [b, Cfg.conf + "/" + root.known[b][1] + "/Local State"]))
    stdout: StdioCollector { onStreamFinished: { const out = {}; for (const l of text.split("\n")) if (l) try { const p = JSON.parse(l); out[p.b] = p } catch (e) {} root.people = out } }
  }
}
