pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import qs.services
import "Schema.js" as Schema

// Turns settings into real system changes. Nothing here overwrites your own files (a new ~/.face keeps the old one):
// Hyprland reads ~/.config/hypr/akari.lua and the files in akari/ that it loads, everything else lives in ~/.config/akari.
Singleton {
  id: root
  readonly property var o: Cfg.o
  function sh(cmd) { Quickshell.execDetached(["sh", "-c", cmd]) }
  // What song is this? Records eight seconds of what the PC plays and asks Shazam through songrec.
  function listen() { sh("command -v songrec >/dev/null || { notify-send -a Capture \"Get 'Sound' in Akari Hello to find songs\"; exit; }; notify-send -a Capture 'Listening…'; f=$(mktemp --suffix=.wav); timeout 8 pw-record -P '{ stream.capture.sink=true }' \"$f\"; r=$(songrec audio-file-to-recognized-song \"$f\"); rm -f \"$f\"; s=$(printf %s \"$r\" | jq -r '.track | select(.) | .title + \" by \" + .subtitle'); [ -n \"$s\" ] && notify-send -a Capture \"$s\" || notify-send -a Capture 'No match for that song'") }
  // Drag over something on screen: its text, or what its QR code says, goes to the clipboard.
  function grab(what) {
    const tool = what === "code" ? "zbarimg" : "tesseract", read = what === "code" ? "zbarimg -q --raw -" : "tesseract - - -l " + q(Cfg.o.record.lang) + " 2>/dev/null"
    sh("sleep 0.6; command -v " + tool + " >/dev/null || { notify-send -a Capture \"Get 'Recording and text from the screen' in Akari Hello for this\"; exit; }; area=$(slurp) || exit; t=$(grim -g \"$area\" - | " + read + "); [ -n \"$t\" ] && printf %s \"$t\" | wl-copy && notify-send -a Capture 'Copied' \"$t\" || notify-send -a Capture 'Nothing to read there'")
  }
  // Hands a request to Claude Code or OpenCode in a terminal: what = theme, look, bar or ask. The terminal stays open when something went wrong.
  readonly property string tool: Quickshell.shellDir + "/../bin/akari"
  function askAi(what, text) { sh(Cfg.o.apps.terminal + " sh -c " + q("\"$@\" || { echo; printf \"Press Enter to close \"; read x; }") + " sh " + q(tool) + " ai " + what + (text.trim() ? " " + q(text.trim()) : "")) }
  function q(s) { return "'" + String(s).replace(/'/g, "'\\''") + "'" }
  function gset(key, value) { sh("gsettings set org.gnome.desktop.interface " + key + " " + q(value)) }

  // ---- colours for other apps ----
  readonly property string stateDir: (Quickshell.env("XDG_STATE_HOME") || Cfg.home + "/.local/state") + "/akari"
  Process { id: stateDirProc; running: true; command: ["mkdir", "-p", root.stateDir]; onExited: { colorsFile.path = root.stateDir + "/colors.json"; if (Cfg.ready) root.writePalette() } }
  FileView { id: colorsFile; printErrors: false }
  function writePalette() {
    if (!colorsFile.path) return
    const out = {}
    for (const k in Theme.all) {
      const key = k.replace(/[A-Z]/g, (m) => "_" + m.toLowerCase()).replace(/_colour(?=_|$)/g, "_color")
      out[key] = Theme.all[k]
    }
    colorsFile.setText(JSON.stringify(out, null, 2) + "\n")
  }

  // ---- screens ----
  property var monitors: []
  readonly property string mainScreen: {
    const names = Quickshell.screens.map((s) => s.name)
    return names.includes(o.displays.main) ? o.displays.main : names[0] || ""
  }
  function shows(where, screen) { return where === "all" || screen.name === mainScreen }
  function refreshMonitors() { monProc.running = true }
  Process {
    id: monProc
    command: ["hyprctl", "monitors", "all", "-j"]
    stdout: StdioCollector { onStreamFinished: { try { root.monitors = JSON.parse(text) } catch (e) { root.monitors = [] } } }
  }

  // ---- keyboard layout ----
  readonly property var layouts: [o.keyboard.layout, o.keyboard.layout2].filter((l, i, a) => l && a.indexOf(l) === i)
  property int layoutNow: 0
  property string typedOn: ""   // the keyboard that switched last; each one keeps its own layout
  Connections {
    target: Hyprland
    function onRawEvent(e) { if (e.name === "activelayout") { root.typedOn = e.data.split(",")[0]; layoutT.restart() } }
  }
  Timer { id: layoutT; interval: 40; running: true; onTriggered: layoutProc.running = true }
  Process {
    id: layoutProc
    command: ["hyprctl", "devices", "-j"]
    stdout: StdioCollector { onStreamFinished: { try {
      const all = JSON.parse(text).keyboards, k = all.find((x) => x.name === root.typedOn) ?? all.find((x) => x.main)
      root.layoutNow = k?.active_layout_index ?? 0
    } catch (e) {} } }
  }

  // ---- sound ----
  readonly property var sink: Pipewire.defaultAudioSink
  readonly property var mic: Pipewire.defaultAudioSource
  readonly property real volume: sink?.audio?.volume ?? 0
  readonly property bool muted: sink?.audio?.muted ?? false
  readonly property real maxVolume: o.sound.boost ? 1.5 : 1
  readonly property string volumeIcon: muted || volume < 0.005 ? "volume_off" : volume < 0.5 ? "volume_down" : "volume_up"
  readonly property var nodes: Pipewire.nodes.values
  // The one that joins several (Together.qml) is no output to choose.
  readonly property var joints: nodes.filter((n) => n.audio && n.isSink && !n.isStream && n.name.startsWith("akari-together-"))
  readonly property var sinks: nodes.filter((n) => n.audio && n.isSink && !n.isStream && !joints.includes(n))
  readonly property var sources: nodes.filter((n) => n.audio && !n.isSink && !n.isStream)
  readonly property var streams: nodes.filter((n) => n.audio && n.isSink && n.isStream)
  PwObjectTracker { objects: [root.sink, root.mic].concat(root.streams).filter((n) => n) }
  function setVolume(v) { if (sink?.audio) { sink.audio.muted = false; sink.audio.volume = Math.min(maxVolume, Math.max(0, v)) } }
  function mute() { if (sink?.audio) sink.audio.muted = !sink.audio.muted }
  function useSink(n) { Pipewire.preferredDefaultAudioSink = n }
  function useSource(n) { Pipewire.preferredDefaultAudioSource = n }
  function nodeName(n) { return n ? n.description || n.nickname || n.name : "" }

  // ---- load ----
  property bool watch: false      // someone besides the bar wants these numbers
  property real cpu: 0
  property real mem: 0
  property var last: [0, 0]
  Timer {
    interval: 2000; repeat: true; triggeredOnStart: true
    running: root.watch || o.bar.start.concat(o.bar.center, o.bar.end).includes("stats")
    onTriggered: { stat.reload(); info.reload() }
  }
  FileView { id: stat; path: "/proc/stat"; onLoaded: {
    const v = text().split("\n")[0].trim().split(/\s+/).slice(1).map(Number), idle = v[3] + v[4], all = v.slice(0, 8).reduce((a, b) => a + b, 0)
    if (all > root.last[1]) root.cpu = 1 - (idle - root.last[0]) / (all - root.last[1])
    root.last = [idle, all]
  } }
  FileView { id: info; path: "/proc/meminfo"; onLoaded: {
    const g = (k) => Number((text().match(new RegExp(k + ":\\s+(\\d+)")) || [0, 1])[1])
    root.mem = 1 - g("MemAvailable") / g("MemTotal")
  } }

  // ---- night light ----
  SystemClock { id: clock; precision: SystemClock.Hours }
  readonly property bool night: {
    const n = o.night, h = clock.hours
    return Cfg.ready && n.on && (!n.schedule || (n.from <= n.to ? h >= n.from && h < n.to : h >= n.from || h < n.to))
  }
  Process { id: sunset; running: root.night; command: ["hyprsunset", "-t", String(Cfg.o.night.temp)] }

  // ---- game mode: no blur, gaps, shadows or window animation until turned off ----
  property bool game: false
  onGameChanged: hypr.restart()

  // ---- optional tools from Akari Hello ----
  property bool hasCava: true
  property bool hasDdc: true
  readonly property bool browsersKnown: DesktopEntries.applications.values.length > 0
  readonly property bool hasBrowser: browsersKnown && DesktopEntries.applications.values.some((e) => !e.noDisplay && (e.categories ?? []).includes("WebBrowser"))
  function checkTools() { if (!helperTools.running) helperTools.running = true }
  Process {
    id: helperTools
    running: true
    command: ["sh", "-c", "command -v cava >/dev/null || echo cava; command -v ddcutil >/dev/null || echo ddc"]
    stdout: StdioCollector { onStreamFinished: { const l = text.split("\n"); root.hasCava = !l.includes("cava"); root.hasDdc = !l.includes("ddc") } }
  }

  // ---- your picture ----
  property string face: ""               // ~/.face, or empty when there is none
  FileView { id: faceFile; path: Cfg.home + "/.face"; printErrors: false; onLoaded: { root.face = ""; root.face = "file://" + path } onLoadFailed: root.face = "" }
  function pickFace() { if (!facePick.running) facePick.running = true }
  onFaceChanged: loginT.restart()
  // An earlier picture is kept as ~/.face.old.
  Process {
    id: facePick
    command: ["sh", "-c", `command -v zenity >/dev/null || { notify-send -a Akari "Can't choose a picture" "Install zenity, or save one as ~/.face"; exit 1; }
      f=$(zenity --file-selection --title="Choose your picture" --file-filter="Pictures | *.png *.jpg *.jpeg *.webp *.gif *.bmp *.svg *.PNG *.JPG *.JPEG *.WEBP" 2>/dev/null) || exit 1
      cp -- "$f" "$HOME/.face.new" || { notify-send -a Akari "Couldn't change your picture" "$f"; exit 1; }
      [ ! -e "$HOME/.face" ] || mv -- "$HOME/.face" "$HOME/.face.old"
      mv -- "$HOME/.face.new" "$HOME/.face"`]
    onExited: (code) => { if (!code) faceFile.reload() }
  }

  // ---- idle and lock ----
  property bool awake: false
  property date awakeAt: new Date()
  onAwakeChanged: if (awake) awakeAt = new Date()
  Process { id: idle; running: Cfg.ready && !root.awake && idleFile.done; command: ["hypridle", "-c", Cfg.dir + "/hypridle.conf"] }
  property bool locked: false           // the shell's own lock screen is up (Lock.qml)
  property bool canLock: false          // it loaded, so it can be used
  readonly property string hyprlock: "pidof hyprlock || hyprlock -c " + q(Cfg.dir + "/hyprlock.conf")
  function lock() { if (canLock && o.lock.app === "shell") locked = true; else sh(hyprlock) }
  FileView { id: idleFile; property bool done: false; printErrors: false; onSaved: { idle.running = false; done = true; idle.running = Qt.binding(() => Cfg.ready && !root.awake) } }
  FileView { id: lockFile; printErrors: false }
  function writeIdle() {
    const i = o.idle, L = "qs -c akari ipc call shell lock || pidof hyprlock || hyprlock -c " + Cfg.dir + "/hyprlock.conf"
    let t = "general {\n  lock_cmd = " + L + "\n  before_sleep_cmd = loginctl lock-session\n}\n"
    const rule = (min, on, off) => { if (min) t += "listener {\n  timeout = " + min * 60 + "\n  on-timeout = " + on + "\n" + (off ? "  on-resume = " + off + "\n" : "") + "}\n" }
    rule(i.lock, "loginctl lock-session")
    rule(i.screen, "hyprctl dispatch 'hl.dsp.dpms({ action = \"disable\" })'", "hyprctl dispatch 'hl.dsp.dpms({ action = \"enable\" })'")
    rule(i.sleep, "systemctl suspend")
    idleFile.path = Cfg.dir + "/hypridle.conf"
    idleFile.setText(t)
  }
  function writeLock() {
    const c = (x) => "rgb(" + hex(x) + ")"
    lockFile.path = Cfg.dir + "/hyprlock.conf"
    lockFile.setText("background {\n  path = " + (Walls.still || "screenshot") + "\n  blur_passes = 3\n  blur_size = 6\n  brightness = 0.6\n}\n"
      + "label {\n  text = $TIME\n  color = " + c(Theme.all.onSurface) + "\n  font_size = 110\n  font_family = " + o.fonts.ui + " Bold\n  position = 0, 160\n  halign = center\n  valign = center\n}\n"
      + "input-field {\n  size = 320, 56\n  rounding = -1\n  outline_thickness = 2\n  outer_color = " + c(Theme.primary) + "\n  inner_color = " + c(Theme.surface) + "\n  font_color = " + c(Theme.all.onSurface) + "\n  placeholder_text = Password\n  position = 0, -40\n  halign = center\n  valign = center\n}\n")
  }

  // ---- login screen (SDDM) ----
  // SDDM can't read your home folder, so colours, wallpaper and your picture are copied to a folder install.sh made for it.
  readonly property string loginDir: "/var/lib/akari"
  property bool login: false
  Process { running: true; command: ["test", "-w", root.loginDir]; onExited: (code) => { root.login = code === 0; if (root.login) loginT.restart() } }
  Timer { id: loginT; interval: 800; onTriggered: root.writeLogin() }
  FileView { id: loginFile; printErrors: false; onSaved: root.sh("chmod 644 " + root.loginDir + "/login.conf") }
  function writeLogin() {
    if (!login || !Cfg.ready) return
    const p = Theme.p, l = o.login, pic = l.wall && Walls.still, s = (v) => "\"" + String(v).replace(/[\\"\n]/g, "") + "\""
    if (pic) sh("install -m644 " + q(Walls.still) + " " + loginDir + "/wallpaper.new && mv " + loginDir + "/wallpaper.new " + loginDir + "/wallpaper")
    const mine = loginDir + "/face"
    sh(face ? "install -m644 " + q(face.slice(7)) + " " + mine + ".new && mv " + mine + ".new " + mine : "rm -f " + mine)
    loginFile.path = loginDir + "/login.conf"
    loginFile.setText("[General]\n" + [["background", pic ? "file://" + loginDir + "/wallpaper" : ""], ["blur", l.blur], ["dim", l.dim], ["greeting", l.greeting], ["clock", o.bar.clock.replace(":ss", "")], ["clockStyle", o.lock.clock], ["clockOne", Theme.dark ? Theme.all.primary : Theme.all.primaryContainer], ["clockTwo", Theme.dark ? Theme.all.secondary : Theme.all.secondaryContainer], ["clockHand", Theme.dark ? Theme.all.primary : Theme.all.tertiary],
      ["font", o.fonts.ui], ["shape", o.look.shape], ["user", Quickshell.env("USER")], ["face", face ? "file://" + mine : ""], ["bg", p[0]], ["card", p[1]], ["ctl", p[2]], ["fg", p[4]], ["dimText", p[5]], ["accent", p[6]], ["ink", Theme.ink], ["bad", p[8]],
      ["primaryC", Theme.all.primaryContainer], ["primaryInk", Theme.primaryInk], ["secondC", Theme.all.secondaryContainer], ["secondInk", Theme.secondInk], ["third", Theme.third],
      ["thirdC", Theme.all.tertiaryContainer], ["thirdInk", Theme.thirdInk], ["badC", Theme.badC], ["badInk", Theme.badInk]].map((x) => x[0] + "=" + s(x[1])).join("\n") + "\n")
  }

  // ---- Hyprland ----
  function hex(c) { return String(Qt.color(c)).slice(-6) }
  property var appCommands: []         // [{ command, id, name }] from arch/extras.json
  FileView {
    id: extrasFile
    path: Quickshell.shellDir + "/../arch/extras.json"
    printErrors: false
    onLoaded: {
      try {
        const list = []
        for (const g of (JSON.parse(text()).groups ?? [])) for (const it of (g.items ?? [])) if (it.command) list.push({ command: it.command, id: it.id, name: it.name })
        root.appCommands = list
        if (Cfg.ready) hypr.restart()
      } catch (e) { root.appCommands = [] }
    }
  }
  function action(id, custom) {
    const a = Schema.ACTIONS.find((x) => x.a === id), J = JSON.stringify
    if (!a) return ""
    if (a.lua) return a.lua
    if (a.space) return "function() akariSpace(" + J(a.space) + ", " + J(" " + Schema.SPACES[a.space][0].join(" ") + " ") + ", " + J(Schema.SPACES[a.space][1]) + ") end"
    const cmd = a.ipc ? "qs -c akari ipc call shell " + a.ipc : a.cmd ? a.cmd : a.app === "terminal" ? o.apps.terminal
      : a.app ? "gtk-launch " + (o.apps[a.app] || (a.app === "files" ? "thunar" : "firefox")).replace(/\.desktop$/, "") : custom || "true"
    const app = root.appCommands.find((x) => x.command === cmd)
    if (app) {
      const run = "command -v " + q(cmd) + " >/dev/null || { notify-send -a Akari " + q(app.name + " is not installed") + " " + q("Open Akari Hello to get it") + "; exit; }; exec " + q(cmd)
      return "hl.dsp.exec_cmd(" + J("sh -c " + q(run)) + ")"
    }
    return "hl.dsp.exec_cmd(" + J(cmd) + ")"
  }
  readonly property var spacesUsed: Object.keys(Schema.SPACES).filter((n) => o.keys.some((b) => b.k && Schema.ACTIONS.find((x) => x.a === b.a)?.space === n))
  // The space an app always opens in, while a shortcut uses it. c: its window classes.
  function spaceOf(c) { return spacesUsed.find((n) => c.some((x) => Schema.SPACES[n][0].includes(x.toLowerCase()))) ?? "" }
  // What the user chose for each app, with anything that isn't right left out: [{ n: name, c: window classes, as, size, space, stay,
  // screen, see: opacity, awake, hide }].
  readonly property var appRules: (Array.isArray(o.win.rules) ? o.win.rules : []).filter((r) => r && Array.isArray(r.c) && r.c.length && r.c.every((c) => typeof c === "string" && c)).map((r) => ({
    n: String(r.n || r.c[0]), c: r.c, as: ["float", "maximize", "fullscreen"].includes(r.as) ? r.as : "", size: [40, 60, 80].includes(r.size) ? r.size : 0, space: r.space >= 1 && r.space <= 10 ? Math.round(r.space) : 0, stay: r.stay === true,
    screen: typeof r.screen === "string" ? r.screen : "", see: r.see >= 30 && r.see < 100 ? Math.round(r.see) : 100, awake: r.awake === true, hide: r.hide === true }))
  // The files in ~/.config/hypr/akari, by name, in the order akari.lua loads them.
  function lua() {
    const J = JSON.stringify, w = o.win, m = o.mouse, k = o.keyboard, t = o.touchpad, g = game, files = {}
    let out
    const add = (s) => out.push(s), file = (name) => { out = files[name] = [] }
    file("monitors")
    for (const [name, d] of Object.entries(o.displays.each)) {
      if (d.off) { add("hl.monitor({ output = " + J(name) + ", disabled = true })"); continue }
      add("hl.monitor({ output = " + J(name) + ", mode = " + J(d.mode || "preferred") + ", position = " + J(d.x === undefined ? "auto" : d.x + "x" + d.y) + ", scale = " + (d.scale || 1) + ", transform = " + (d.transform || 0) + " })")
    }
    file("pointer")
    if (o.pointer.theme) add("hl.env(\"XCURSOR_THEME\", " + J(o.pointer.theme) + ")\nhl.env(\"HYPRCURSOR_THEME\", " + J(o.pointer.theme) + ")")
    add("hl.env(\"XCURSOR_SIZE\", \"" + o.pointer.size + "\")\nhl.env(\"HYPRCURSOR_SIZE\", \"" + o.pointer.size + "\")")
    add(`hl.config({
  cursor = { hide_on_key_press = ${o.pointer.hideTyping}, inactive_timeout = ${o.pointer.hideAfter} },
})`)
    file("look")
    add(`hl.config({
  general = {
    layout = ${J(w.layout)}, gaps_in = ${g ? 0 : w.gapIn}, gaps_out = ${g ? 0 : w.gapOut}, border_size = ${w.border},
    allow_tearing = ${o.displays.tearing || g},
    col = { active_border = "rgb(${hex(Theme.primary)})", inactive_border = "rgb(${hex(Theme.outlineVariant)})" },
  },
  decoration = {
    rounding = ${g ? 0 : w.radius}, rounding_power = ${w.power.toFixed(1)}, inactive_opacity = ${(g ? 1 : w.inactive / 100).toFixed(2)}, dim_inactive = ${w.dim && !g}, dim_strength = 0.2,
    shadow = { enabled = ${w.shadow && !g}, range = 24, render_power = 3, color = "rgba(00000055)" },
    blur = { enabled = ${w.blur && !g}, size = ${w.blurSize}, passes = 3 },
  },
  misc = { vrr = ${o.displays.vrr}, disable_hyprland_logo = true, disable_splash_rendering = true, allow_session_lock_restore = true, font_family = ${J(o.fonts.ui)} },
})`)
    file("input")
    add(`hl.config({
  input = {
    kb_layout = ${J(layouts.join())}, kb_variant = ${J(k.variant + (k.variant && layouts[1] ? "," : ""))}, kb_options = ${J([layouts[1] ? k.toggle : "", k.options].filter((x) => x).join())},
    repeat_rate = ${k.rate}, repeat_delay = ${k.delay}, numlock_by_default = ${k.numlock},
    sensitivity = ${(m.speed / 100).toFixed(2)}, accel_profile = ${J(m.accel)}, natural_scroll = ${m.natural},
    scroll_factor = ${m.scroll.toFixed(1)}, left_handed = ${m.left}, follow_mouse = ${m.focus},
    touchpad = { tap_to_click = ${t.tap}, natural_scroll = ${t.natural}, disable_while_typing = ${t.typing} },
  },
})`)
    if (t.swipe) add("hl.gesture({ fingers = " + t.swipe + ", direction = \"horizontal\", action = \"workspace\" })")
    file("animations")
    add(`hl.config({
  animations = { enabled = ${w.anim !== "off" && !g} },
})`)
    const speed = { spring: 1, smooth: 1.3, snappy: 0.6 }[w.anim] || 1, S = (n) => (n * speed).toFixed(1)
    add(`hl.curve("akari", { type = "bezier", points = { {0.2, 1}, {0.3, 1} } })
hl.curve("akariSpring", { type = "spring", mass = 1, stiffness = 210, damping = 21 })
hl.animation({ leaf = "windows", enabled = true, speed = ${S(4.5)}, ${w.anim === "spring" ? "spring = \"akariSpring\"" : "bezier = \"akari\""}, style = "popin 85%" })
hl.animation({ leaf = "fade", enabled = true, speed = ${S(3)}, bezier = "akari" })
hl.animation({ leaf = "border", enabled = true, speed = ${S(5)}, bezier = "akari" })
hl.animation({ leaf = "workspaces", enabled = true, speed = ${S(5)}, bezier = "akari", style = ${J(w.spaces)} })`)
    file("rules")
    add(`hl.layer_rule({ name = "akari", match = { namespace = "akari.*" }, no_anim = true, blur = ${o.look.blur && o.look.opacity < 100 && !g}, ignore_alpha = 0.3 })
hl.layer_rule({ name = "bar-wave", match = { namespace = "bar-wave-akari" }, no_anim = true })
hl.window_rule({ name = "akari-picture", match = { title = "^Choose your picture$" }, float = true, center = true, size = "900 600" })
hl.window_rule({ name = "akari-settings", match = { class = "^org.quickshell$", title = "^Settings$" }, float = true, center = true })
hl.window_rule({ name = "akari-hello", match = { class = "^org.quickshell$", title = "^Akari Hello$" }, float = true, center = true })
hl.window_rule({ name = "akari-shot", match = { class = "^org.quickshell$", title = "^Edit screenshot$" }, float = true, center = true })`)
    // Only the spaces that have a shortcut, or their apps would open where you can't get to them.
    file("spaces")
    const used = spacesUsed
    if (used.length) add(`-- Shows or hides a space. Starts its app when it isn't running, and fetches its windows from other workspaces.
function akariSpace(name, classes, cmd)
  local space, there, fetched = "special:" .. name, false, false
  for _, w in ipairs(hl.get_windows()) do
    if classes:find(" " .. w.class:lower() .. " ", 1, true) then
      there = true
      if not w.workspace or w.workspace.name ~= space then
        hl.dispatch(hl.dsp.window.move({ window = "address:" .. w.address, workspace = space, follow = false }))
        fetched = true
      end
    end
  end
  local now = hl.get_active_special_workspace()
  local open = now and now.name == space
  if not there and not open then hl.exec_cmd(cmd) end
  if not (open and fetched) then hl.dispatch(hl.dsp.workspace.toggle_special(name)) end
end`)
    for (const n of used) add(`hl.workspace_rule({ workspace = "special:${n}", gaps_out = 60 })
hl.window_rule({ name = "akari-${n}", match = { class = "(?i)^(${Schema.SPACES[n][0].join("|")})$" }, workspace = "special:${n}" })`)
    // After the spaces, because the last rule that fits wins.
    file("apps")
    appRules.forEach((r, i) => {
      const own = "match = { class = " + J("^(?i:" + r.c.map((c) => c.replace(/[^\w\s-]/g, "\\$&")).join("|") + ")$"), name = "hl.window_rule({ name = \"akari-app-" + i, all = [], main = []
      // What floats by itself is a dialog or something small, so how the app opens leaves that alone.
      if (r.as === "float") { main.push("float = true", "center = true"); if (r.size) main.push("size = \"monitor_w*" + r.size / 100 + " monitor_h*" + r.size / 100 + "\"") }
      else if (r.as) main.push(r.as + " = true")
      if (!spaceOf(r.c)) {
        if (r.space) all.push("workspace = \"" + r.space + (r.stay ? " silent" : "") + "\"")
        else if (r.screen) all.push("monitor = " + J(r.screen))
      }
      if (r.see < 100) all.push("opacity = \"" + r.see / 100 + " " + r.see / 100 + " 1\"")
      if (r.awake) all.push("idle_inhibit = \"focus\"")
      if (r.hide) all.push("no_screen_share = true")
      if (main.length) add(name + "-main\", " + own + ", float = false }, " + main.join(", ") + " })")
      if (all.length) add(name + "\", " + own + " }, " + all.join(", ") + " })")
    })
    file("binds")
    for (const b of o.keys) { const a = action(b.a, b.c); if (b.k && a) add("hl.bind(" + J(b.k) + ", " + a + ")") }
    // On release, and Hyprland itself skips it when Super was used for a shortcut, a drag or scrolling.
    if (o.launcher.tap) add("hl.bind(\"SUPER + SUPER_L\", " + action("launcher") + ", { release = true, non_consuming = true })")
    const step = o.sound.step
    add(`hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l ${o.sound.boost ? 1.5 : 1} @DEFAULT_AUDIO_SINK@ ${step}%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ ${step}%-"), { locked = true, repeating = true })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { locked = true })`)
    file("autostart")
    if (o.apps.startup.trim()) add("hl.on(\"hyprland.start\", function()\n" + o.apps.startup.split(";").filter((c) => c.trim()).map((c) => "  hl.exec_cmd(" + J(c.trim()) + ")").join("\n") + "\nend)")
    const head = "-- Written by Akari's settings. Change things there, or put your own lines in custom.lua.", texts = {}
    for (const name in files) texts["akari/" + name] = [head, ...files[name]].join("\n\n") + "\n"
    texts.akari = head + "\n" + Object.keys(files).map((name) => "require(\"akari." + name + "\")").join("\n") + "\n"
    return texts
  }
  property var luaNow: ({})
  // Writes only what changed, and akari.lua last, so it never loads a file that isn't there yet.
  Timer { id: hypr; interval: 400; onTriggered: {
    if (luaWrite.running) { restart(); return }
    const now = root.lua(), changed = Object.keys(now).filter((n) => now[n] !== root.luaNow[n])
    if (!changed.length) return
    root.luaNow = now
    luaWrite.command = ["sh", "-c", 'cd "$1" && mkdir -p akari || exit; shift; while [ $# -gt 1 ]; do printf %s "$2" > "$1.lua.new" && mv -f "$1.lua.new" "$1.lua" || exit; shift 2; done; hyprctl reload', "sh", Cfg.conf + "/hypr"].concat(...changed.map((n) => [n, now[n]]))
    luaWrite.running = true
  } }
  Process { id: luaWrite; onExited: (code) => { if (code) root.luaNow = {}; later.restart() } }
  Timer { id: later; interval: 700; onTriggered: root.refreshMonitors() }

  // ---- fonts, pointer, icons, app colours ----
  FileView { id: fontFile; printErrors: false; onSaved: root.sh("fc-cache") }
  function writeFonts() {
    const f = o.fonts, bool = (b) => b ? "true" : "false"
    gset("font-name", f.ui + " " + f.apps); gset("document-font-name", f.doc + " " + f.apps); gset("monospace-font-name", f.mono + " " + f.apps)
    gset("text-scaling-factor", f.scale); gset("font-antialiasing", f.aa); gset("font-hinting", f.hint); gset("font-rgba-order", f.rgb)
    const esc = (s) => String(s).replace(/&/g, "&amp;").replace(/</g, "&lt;")
    const alias = (a, b) => `  <match><test name="family"><string>${a}</string></test><edit name="family" mode="prepend" binding="strong"><string>${esc(b)}</string></edit></match>\n`
    const edit = (n, t, v) => `<edit name="${n}" mode="assign"><${t}>${v}</${t}></edit>`
    fontFile.path = Cfg.conf + "/fontconfig/conf.d/99-akari.conf"
    fontFile.setText(`<?xml version="1.0"?>\n<!DOCTYPE fontconfig SYSTEM "fonts.dtd">\n<fontconfig>\n` + alias("sans-serif", f.ui) + alias("system-ui", f.ui) + alias("serif", f.doc) + alias("monospace", f.mono)
      + `  <match target="font">${edit("antialias", "bool", bool(f.aa !== "none"))}${edit("hinting", "bool", bool(f.hint !== "none"))}${edit("hintstyle", "const", "hint" + f.hint)}${edit("rgba", "const", f.aa === "rgba" ? f.rgb : "none")}</match>\n</fontconfig>\n`)
  }
  function writePointer() {
    if (o.pointer.theme) { gset("cursor-theme", o.pointer.theme); sh("hyprctl setcursor " + q(o.pointer.theme) + " " + o.pointer.size) }
    gset("cursor-size", o.pointer.size)
    writeXPointer()
  }
  // Chromium's X11 side, so Spotify and Steam, never reads XCURSOR_THEME. It takes the theme called "default", which is Adwaita
  // until the user has one. One that is a link or has pointers of its own is left alone, and a file of the user's is kept as a copy.
  function writeXPointer() {
    const t = o.pointer.theme === "default" ? "" : o.pointer.theme
    sh(`d=${q((Quickshell.env("XDG_DATA_HOME") || Cfg.home + "/.local/share") + "/icons/default")}; f="$d/index.theme"; old="$f.before-akari"; t=${q(t)}
      if [ -L "$d" ] || [ -e "$d/cursors" ]; then exit; fi
      mine() { grep -qs '^# Written by Akari' "$f"; }
      if [ -z "$t" ]; then mine || exit; rm "$f"; if [ -e "$old" ]; then mv "$old" "$f"; else rmdir "$d"; fi; exit; fi
      mkdir -p "$d" || exit
      if [ -e "$f" ] && ! mine; then mv "$f" "$old" || exit; fi
      printf '# Written by Akari, from Settings > Mouse & keyboard.\\n[Icon Theme]\\nName=Default\\nInherits=%s\\n' "$t" > "$f"`)
  }
  FileView { id: kitty; printErrors: false; onSaved: root.sh("pkill -USR1 -x kitty") }
  FileView { id: gtk; printErrors: false; onSaved: {
    // Adds one import line to gtk.css, once. Remove it and turn off "Colour apps too" to undo.
    root.sh(`for v in 3 4; do d=${root.q(Cfg.conf)}/gtk-$v.0; mkdir -p "$d"; cp ${root.q(Cfg.dir + "/gtk.css")} "$d/akari.css"; touch "$d/gtk.css"; grep -q akari.css "$d/gtk.css" || sed -i '1{h;s/.*/@import url("akari.css");/;G}' "$d/gtk.css"; [ -s "$d/gtk.css" ] || echo '@import url("akari.css");' > "$d/gtk.css"; done`)
  } }
  FileView { id: kde; printErrors: false; onSaved: {
    // Picks the scheme for KDE apps, unless you already chose one. They read it when they start.
    root.sh("command -v kwriteconfig6 >/dev/null || exit 0; k='--file kdeglobals --group UiSettings --key ColorScheme'; [ -n \"$(kreadconfig6 $k)\" ] || kwriteconfig6 $k Akari")
  } }
  FileView { id: cava; printErrors: false; onSaved: {
    // Selects the theme once, unless you set your own. USR2 makes an open cava read its colours again.
    root.sh(`command -v cava >/dev/null || exit 0; f=${root.q(Cfg.conf + "/cava/config")}; if [ ! -s "$f" ]; then printf "[color]\\ntheme = 'akari'\\n" > "$f"; elif ! grep -Eq "^[[:space:]]*(theme|foreground|gradient)[[:space:]]*=" "$f"; then if grep -q '^\\[color\\]' "$f"; then sed -i "/^\\[color\\]/a theme = 'akari'" "$f"; else printf "\\n[color]\\ntheme = 'akari'\\n" >> "$f"; fi; fi; pkill -USR2 -x cava`)
  } }
  FileView { id: btop; printErrors: false; onSaved: {
    root.sh(`command -v btop >/dev/null || exit 0; f=${root.q(Cfg.conf + "/btop/btop.conf")}; if [ ! -s "$f" ]; then echo 'color_theme = "akari"' > "$f"; else sed -i 's/^color_theme = "Default"/color_theme = "akari"/' "$f"; fi; pkill -USR2 -x btop`)
  } }
  function writeMonitors(c) {
    const gradient = ["green", "teal", "sky", "sapphire", "blue", "lavender", "mauve", "maroon"]
    cava.path = Cfg.conf + "/cava/themes/akari"
    cava.setText("[color]\nbackground = default\nforeground = '" + c.onSurface + "'\ngradient = 1\ngradient_count = 8\n"
      + gradient.map((n, i) => "gradient_color_" + (i + 1) + " = '" + c[n] + "'").join("\n") + "\n")
    const t = {
      main_bg: c.surface, main_fg: c.onSurface, title: c.onSurface, hi_fg: c.primary,
      selected_bg: c.surfaceContainer, selected_fg: c.primary, inactive_fg: c.outline,
      graph_text: c.tertiary, meter_bg: c.outline, proc_misc: c.tertiary,
      cpu_box: c.mauve, mem_box: c.green, net_box: c.maroon, proc_box: c.blue,
      div_line: c.outlineVariant, box_border: c.outline, box_title: c.primary, box_hi: c.tertiary
    }
    const ramp = (names, cols) => names.forEach((n) => ["start", "mid", "end"].forEach((s, i) => t[n + "_" + s] = cols[i]))
    ramp(["temp"], [c.green, c.yellow, c.red])
    ramp(["cpu"], [c.teal, c.sapphire, c.lavender])
    ramp(["free"], [c.mauve, c.lavender, c.blue])
    ramp(["cached"], [c.sapphire, c.blue, c.lavender])
    ramp(["available"], [c.peach, c.maroon, c.red])
    ramp(["used"], [c.green, c.teal, c.sky])
    ramp(["download"], [c.peach, c.maroon, c.red])
    ramp(["upload"], [c.green, c.teal, c.sky])
    ramp(["process"], [c.sapphire, c.lavender, c.mauve])
    btop.path = Cfg.conf + "/btop/themes/akari.theme"
    btop.setText(Object.keys(t).map((k) => "theme[" + k + "]=\"" + t[k] + "\"").join("\n") + "\n")
  }
  function writeKde(c) {
    const rows = (list) => list.map((x) => x[0] + "=" + x[1]).join("\n") + "\n"
    const section = (name, bg, alt, fg, dim, active, hover) => "\n[Colors:" + name + "]\n" + rows([
      ["BackgroundNormal", bg], ["BackgroundAlternate", alt], ["ForegroundNormal", fg], ["ForegroundInactive", dim],
      ["ForegroundActive", active], ["ForegroundLink", c.klink], ["ForegroundVisited", c.kvisited],
      ["ForegroundNegative", c.knegative], ["ForegroundNeutral", c.kneutral], ["ForegroundPositive", c.kpositive],
      ["DecorationFocus", c.primary], ["DecorationHover", hover]
    ])
    const selected = (name) => "\n[Colors:" + name + "]\n" + rows([
      ["BackgroundNormal", c.primary], ["BackgroundAlternate", c.primary],
      ["ForegroundNormal", c.onPrimary], ["ForegroundInactive", c.onPrimary], ["ForegroundActive", c.onPrimary],
      ["ForegroundLink", c.klinkSelection], ["ForegroundVisited", c.kvisitedSelection],
      ["ForegroundNegative", c.knegativeSelection], ["ForegroundNeutral", c.kneutralSelection], ["ForegroundPositive", c.kpositiveSelection],
      ["DecorationFocus", c.primary], ["DecorationHover", c.secondary]
    ])
    const viewHover = Theme.dark ? c.inversePrimary : c.secondaryFixed
    let text = "[General]\nName=Akari\nColorScheme=Akari\nshadeSortColumn=true\n\n[KDE]\ncontrast=4\n"
    text += "\n[ColorEffects:Disabled]\nColor=" + c.surfaceContainer + "\nColorAmount=0.5\nColorEffect=3\nContrastAmount=0\nContrastEffect=0\nIntensityAmount=0\nIntensityEffect=0\n"
    text += "\n[ColorEffects:Inactive]\nChangeSelectionColor=true\nColor=" + c.surfaceContainerLowest + "\nColorAmount=0.025\nColorEffect=0\nContrastAmount=0.1\nContrastEffect=0\nEnable=" + (Theme.dark ? "true" : "false") + "\nIntensityAmount=0\nIntensityEffect=0\n"
    text += section("Button", c.surfaceContainerHigh, c.surfaceContainerHighest, c.onSurface, c.outline, c.onSurface, c.primary)
    text += section("Complementary", c.surfaceContainer, c.surface, c.onSurfaceVariant, c.outline, c.inverseSurface, c.primary)
    text += section("Header", c.surfaceContainer, c.surfaceContainer, c.onSurfaceVariant, c.outline, c.inverseSurface, c.primary)
    text += section("Header][Inactive", c.surfaceContainer, c.surfaceContainer, c.onSurfaceVariant, c.outline, c.inverseSurface, c.primary)
    text += section("Tooltip", c.surfaceContainer, c.surfaceContainerHighest, c.onSurface, c.outline, c.onSurface, c.primary)
    text += section("View", Theme.dark ? c.surfaceDim : c.surfaceBright, c.surfaceContainer, c.onSurface, c.outline, c.inverseSurface, viewHover)
    text += section("Window", c.surfaceContainer, c.surfaceContainerHighest, c.onSurfaceVariant, c.outline, c.klink, c.primary)
    text += selected("Selection")
    text += "\n[WM]\nactiveBackground=" + c.surfaceContainerHighest + "\nactiveBlend=" + (Theme.dark ? "252,252,252" : "227,229,231")
      + "\nactiveForeground=" + c.onSurface + "\ninactiveBackground=" + c.secondaryContainer
      + "\ninactiveBlend=" + (Theme.dark ? "161,169,177" : "239,240,241")
      + "\ninactiveForeground=" + (Theme.dark ? c.onSecondaryContainer : c.onSurfaceVariant) + "\n"
    kde.path = (Quickshell.env("XDG_DATA_HOME") || Cfg.home + "/.local/share") + "/color-schemes/Akari.colors"
    kde.setText(text)
  }
  // GTK 3 ignores color-scheme. It needs its own switch, and adw-gtk3 (if installed) to use the shell's colours.
  // A GTK theme you picked yourself is left alone.
  function writeGtk3() {
    const dark = Theme.dark
    sh(`d=${q(Cfg.conf + "/gtk-3.0")}; f="$d/settings.ini"; k=gtk-application-prefer-dark-theme; mkdir -p "$d"; touch "$f"
      if grep -q "^$k *=" "$f"; then sed -i "s/^$k *=.*/$k=${dark ? 1 : 0}/" "$f"
      elif grep -q '^\\[Settings\\]' "$f"; then sed -i "/^\\[Settings\\]/a $k=${dark ? 1 : 0}" "$f"
      else printf '[Settings]\\n%s\\n' "$k=${dark ? 1 : 0}" >> "$f"; fi
      case "$(gsettings get org.gnome.desktop.interface gtk-theme)" in "''"|"'Adwaita'"|"'adw-gtk3'"|"'adw-gtk3-dark'") ;; *) exit ;; esac
      t=Adwaita; for x in "$HOME/.themes" "$HOME/.local/share/themes" /usr/share/themes; do [ -d "$x/adw-gtk3" ] && t=adw-gtk3${dark ? "-dark" : ""}; done
      gsettings set org.gnome.desktop.interface gtk-theme "$t"`)
  }
  // A colour for GTK CSS, with alpha when it is see-through.
  function cssColor(color, alpha) {
    const q = Qt.color(color), a = alpha === undefined ? q.a : Math.max(0, Math.min(1, alpha))
    if (a >= 0.999) return "#" + hex(color)
    return "rgba(" + Math.round(q.r * 255) + ", " + Math.round(q.g * 255) + ", " + Math.round(q.b * 255) + ", " + (Math.round(a * 100) / 100) + ")"
  }
  // Thunar is a GTK app, so the named colours above reach it. These rules give it the shell's cards,
  // rounded controls and transparency (the Opacity setting). Thunar reads it when it starts.
  function thunarCss(c) {
    const op = Theme.opacity, cardA = op < 1 ? 0.55 : 1, fieldA = op < 1 ? 0.65 : 1
    const col = (x, a) => cssColor(x, a)
    const win = col(c.surface, op), card = col(c.surfaceContainerLow, cardA), field = col(c.surfaceContainerHigh, fieldA)
    const fieldFocus = col(c.surfaceContainer, fieldA), fg = col(c.onSurface), dim = col(c.onSurfaceVariant)
    const primary = col(c.primary), hover = col(c.onSurface, 0.08), tint = col(c.primary, 0.18)
    const secondBg = col(c.secondaryContainer), secondInk = col(c.onSecondaryContainer), line = col(c.outlineVariant)
    const motion = Cfg.o.motion.speed > 0 && Theme.ms(160) > 0, trans = Theme.ms(160), fade = Theme.ms(300)
    const tr = (p) => motion ? "  transition: " + p.split(", ").map((x) => x + " " + trans + "ms ease").join(", ") + ";\n" : ""
    const anim = motion ? "\n.thunar .sidebar, .thunar .standard-view { animation: akari-thunar-in " + fade + "ms ease both; }\n"
      + ".thunar .sidebar { animation-delay: " + Theme.ms(50) + "ms; }\n"
      + ".thunar .standard-view { animation-delay: " + Theme.ms(90) + "ms; }\n"
      + "@keyframes akari-thunar-in { from { opacity: 0; } to { opacity: 1; } }" : ""
    return `/* Thunar in the shell's palette and opacity. Reopen Thunar after a change. */
.thunar.background {
  background-color: ${win};
  background-image: none;
  color: ${fg};
}
.thunar .titlebar,
.thunar headerbar {
  background-color: transparent;
  background-image: none;
  border: none;
  box-shadow: none;
}
.thunar .titlebar {
  padding: 8px 10px 2px 10px;
}
.thunar .titlebutton.close {
  margin: 0 12px 0 0;
}
.thunar menubar {
  background-color: transparent;
  background-image: none;
  border: none;
  box-shadow: none;
}
.thunar toolbar {
  background-color: transparent;
  background-image: none;
  border: none;
  box-shadow: none;
  padding: 4px 8px;
}
.thunar toolbar button {
  margin: 0 2px;
  padding: 6px;
  border: none;
  border-radius: 10px;
  background-color: transparent;
  background-image: none;
  box-shadow: none;
${tr("background-color, color")}}
.thunar toolbar button:hover {
  background-color: ${hover};
}
.thunar toolbar button:checked {
  background-color: ${tint};
  color: ${primary};
}
.thunar button.toggle:checked {
  color: ${primary};
}
.thunar .image-button {
  margin: 0 0 0 4px;
  padding: 6px;
  border-radius: 12px;
${tr("background-color")}}
.thunar .image-button:hover {
  background-color: ${hover};
}
.thunar paned > separator {
  min-width: 4px;
  min-height: 4px;
  background-color: transparent;
  background-image: none;
  border: none;
  box-shadow: none;
}
.thunar .sidebar {
  padding: 6px 4px 6px 8px;
  background-color: transparent;
  background-image: none;
  border: none;
  box-shadow: none;
}
.thunar .sidebar .view {
  padding: 6px 4px;
  border-radius: 12px;
  background-color: transparent;
  background-image: none;
  color: ${fg};
${tr("background-color, color")}}
.thunar .sidebar .view:hover {
  background-color: ${hover};
}
.thunar .sidebar .view:selected {
  background-color: ${secondBg};
  color: ${secondInk};
}
.thunar .standard-view {
  margin: 8px 12px 0 2px;
  padding: 10px;
  border: none;
  border-radius: 16px;
  background-color: ${card};
  background-image: none;
  box-shadow: none;
${tr("background-color")}}
.thunar .standard-view viewport,
.thunar .standard-view .view,
.thunar .standard-view .view *:not(.rubberband) {
  background-color: transparent;
  background-image: none;
}
.thunar .standard-view .view:selected {
  background-color: ${tint};
  color: ${primary};
}
.thunar .standard-view .view *:selected {
  color: ${primary};
}
.thunar .standard-view .rubberband {
  background-color: ${col(c.primary, 0.15)};
  border: 1px solid ${col(c.primary, 0.45)};
}
.thunar .standard-view treeview.view header button {
  background-color: transparent;
  background-image: none;
  border: none;
  box-shadow: none;
  color: ${dim};
}
.thunar notebook {
  background-color: transparent;
}
.thunar notebook > header {
  background-color: transparent;
  background-image: none;
  border: none;
  box-shadow: none;
}
.thunar notebook > header.top {
  padding: 2px 10px 4px 2px;
}
.thunar notebook > header.top > tabs > tab,
.thunar notebook > header.top tabs .reorderable-page {
  margin: 0 4px 0 0;
  padding: 6px 12px;
  border: none;
  border-radius: 12px;
  background-color: transparent;
  background-image: none;
  box-shadow: none;
${tr("background-color, color")}}
.thunar notebook > header.top > tabs > tab:hover,
.thunar notebook > header.top tabs .reorderable-page:hover {
  background-color: ${hover};
}
.thunar notebook > header.top > tabs > tab:checked,
.thunar notebook > header.top tabs .reorderable-page:checked {
  background-color: ${tint};
  color: ${primary};
}
.thunar entry {
  padding: 6px 12px;
  border: 1px solid ${line};
  border-radius: 16px;
  background-color: ${field};
  background-image: none;
  color: ${fg};
  box-shadow: none;
${tr("background-color, border-color")}}
.thunar entry:focus {
  border-color: ${primary};
  background-color: ${fieldFocus};
  box-shadow: none;
}
.thunar entry selection {
  background-color: ${col(c.primary, 0.35)};
  color: ${fg};
}
.thunar .path-bar-button {
  margin: 0 2px;
  padding: 6px 12px;
  border: none;
  border-radius: 16px;
  background-color: ${card};
  background-image: none;
  box-shadow: none;
${tr("background-color, color")}}
.thunar .path-bar-button:hover {
  background-color: ${hover};
}
.thunar .path-bar-button:checked {
  background-color: ${tint};
  color: ${primary};
}
.thunar statusbar {
  margin: 8px 12px 12px 2px;
  padding: 8px 12px;
  border-radius: 14px;
  background-color: ${card};
  background-image: none;
  color: ${dim};
}
.thunar .preview-pane {
  background-color: transparent;
  background-image: none;
  border: none;
  box-shadow: none;
}
.thunar .preview-pane .image,
.thunar box.vertical .image {
  margin: 12px;
}${anim}
`
  }
  // Thunar only lists Home and Desktop until you bookmark the rest, unlike Dolphin's Places.
  function writeThunarBookmarks() {
    root.sh(`f=${q(Cfg.conf + "/gtk-3.0/bookmarks")}; [ -s "$f" ] && exit 0; mkdir -p "$(dirname "$f")"
      for k in DOCUMENTS DOWNLOAD MUSIC PICTURES VIDEOS PUBLICSHARE TEMPLATES PROJECTS; do
        d=$(xdg-user-dir "$k" 2>/dev/null) || continue; [ -d "$d" ] || continue
        if [ "$d" = "$HOME" ] || [ "$d" = "$HOME/Desktop" ]; then continue; fi
        u=$(printf 'file://%s' "$d" | sed 's/ /%20/g')
        grep -qxF "$u" "$f" 2>/dev/null && continue
        printf '%s\\n' "$u" >> "$f"
      done`)
  }
  function writeApps() {
    writePalette()
    gset("color-scheme", Theme.dark ? "prefer-dark" : "prefer-light")
    if (!o.theme.apps) return
    writeGtk3()
    const c = Theme.all
    const gtkRows = [
      ["accent_color", c.primary], ["accent_bg_color", c.primary], ["accent_fg_color", c.onPrimary],
      ["window_bg_color", c.background], ["window_fg_color", c.onBackground],
      ["view_bg_color", c.surfaceContainerLowest], ["view_fg_color", c.onSurface],
      ["headerbar_bg_color", c.surfaceContainer], ["headerbar_fg_color", c.onSurface],
      ["headerbar_backdrop_color", c.surface], ["headerbar_shade_color", c.surfaceContainerHighest],
      ["popover_bg_color", c.surfaceContainer], ["popover_fg_color", c.onSurface],
      ["card_bg_color", c.surfaceContainerLow], ["card_fg_color", c.onSurface],
      ["dialog_bg_color", c.surfaceContainerHigh], ["dialog_fg_color", c.onSurface],
      ["sidebar_bg_color", c.surfaceContainerLow], ["sidebar_fg_color", c.onSurface],
      ["sidebar_backdrop_color", c.surfaceDim], ["sidebar_shade_color", c.surfaceContainerHighest],
      ["destructive_color", c.error], ["destructive_bg_color", c.error], ["destructive_fg_color", c.onError],
      ["success_color", c.success], ["success_bg_color", c.success], ["success_fg_color", c.onSuccess],
      ["warning_color", c.warning], ["warning_bg_color", c.warning], ["warning_fg_color", c.onWarning],
      ["error_color", c.error], ["error_bg_color", c.error], ["error_fg_color", c.onError],
      ["theme_bg_color", c.background], ["theme_fg_color", c.onBackground],
      ["theme_base_color", c.surfaceContainerLowest], ["theme_text_color", c.onSurface],
      ["theme_selected_bg_color", c.primary], ["theme_selected_fg_color", c.onPrimary],
      ["theme_unfocused_bg_color", c.surface], ["theme_unfocused_fg_color", c.onSurfaceVariant],
      ["theme_unfocused_base_color", c.surfaceContainerLow], ["theme_unfocused_text_color", c.onSurface],
      ["theme_unfocused_selected_bg_color", c.secondaryContainer], ["theme_unfocused_selected_fg_color", c.onSecondaryContainer],
      ["insensitive_fg_color", c.outline], ["insensitive_bg_color", c.surfaceContainer],
      ["borders", c.outlineVariant], ["unfocused_borders", c.outlineVariant]
    ]
    gtk.path = Cfg.dir + "/gtk.css"
    gtk.setText(gtkRows.map((x) => "@define-color " + x[0] + " " + x[1] + ";").join("\n") + "\n\n" + thunarCss(c))
    const ansi = Array.from({ length: 16 }, (_, i) => c["term" + i])
    kitty.path = Cfg.conf + "/kitty/akari.conf"
    kitty.setText("background_opacity " + Theme.opacity.toFixed(2) + "\nbackground " + c.surface + "\nforeground " + c.onSurface
      + "\ncursor " + c.primary + "\ncursor_text_color " + c.onPrimary
      + "\nselection_background " + c.primaryContainer + "\nselection_foreground " + c.onPrimaryContainer
      + "\nurl_color " + c.tertiary
      + "\nactive_tab_background " + c.surfaceContainerHigh + "\nactive_tab_foreground " + c.primary
      + "\ninactive_tab_background " + c.surfaceContainerLow + "\ninactive_tab_foreground " + c.onSurfaceVariant
      + "\n" + ansi.map((col, i) => "color" + i + " " + col).join("\n")
      + "\nfont_family " + o.fonts.mono + "\n")
    writeKde(c)
    writeMonitors(c)
    AppColours.write(c, Theme.dark)
    // Universal variables reach every open fish at once. The accent goes last, because it triggers the repaint.
    sh("command -v fish >/dev/null && fish -c " + q([["ink", c.onPrimary], ["ctl", c.surfaceContainerHighest], ["fg", c.onSurface], ["bad", c.error], ["accent", c.primary]].map((x) => "set -U akari_" + x[0] + " " + hex(x[1])).join("; ")))
  }

  // ---- what to redo when a setting changes ----
  readonly property string colors: Object.values(Theme.all).join()
  onColorsChanged: if (Cfg.ready) paint.restart()
  // At login the wallpaper may take a moment to read. Other apps shouldn't flash through the wrong colours meanwhile.
  property int waits: 0
  Timer { id: paint; interval: 600; onTriggered: { if (!Theme.ready && root.waits++ < 5) { restart(); return } root.writeApps(); root.writeLock(); root.writeLogin(); hypr.restart() } }
  Timer { id: fontsT; interval: 500; onTriggered: { root.writeFonts(); root.writeApps(); root.writeLock() } }
  Timer { id: pointT; interval: 300; onTriggered: root.writePointer() }
  Timer { id: idleT; interval: 500; onTriggered: root.writeIdle() }
  Connections { target: Walls; function onStillChanged() { root.writeLock(); loginT.restart() } }
  Connections {
    target: Cfg
    function onReadyChanged() {
      hypr.restart(); idleT.restart(); paint.restart(); root.refreshMonitors()
      root.writeXPointer()
      root.sh("xdg-mime default " + root.q(root.o.apps.files || "thunar.desktop") + " inode/directory")
      root.writeThunarBookmarks()
    }
    function onChanged(key) {
      if (!Cfg.ready) return
      const is = (p) => !key || key.startsWith(p)
      if (["win.", "mouse.", "touchpad.", "keyboard.", "pointer.", "displays.", "keys", "apps.", "sound.", "look.", "fonts.ui"].some(is)) hypr.restart()
      if (is("fonts.")) fontsT.restart()
      if (is("pointer.")) pointT.restart()
      if (is("idle.")) idleT.restart()
      if (is("theme.") || key === "look.opacity") paint.restart()
      if (!key) root.writeLock()
      if (["login.", "lock.clock", "bar.clock", "look.shape", "fonts.ui"].some(is)) loginT.restart()
      if (key === "night.temp" && root.night) root.sh("hyprctl hyprsunset temperature " + root.o.night.temp)
      if (key === "icons.apps") root.gset("icon-theme", root.o.icons.apps)
      if (key === "apps.browser") root.sh("xdg-settings set default-web-browser " + root.q(root.o.apps.browser))
      if (key === "apps.files") root.sh("xdg-mime default " + root.q(root.o.apps.files) + " inode/directory")
      if (key === "apps.editor") root.sh("xdg-mime default " + root.q(root.o.apps.editor) + " text/plain")
      if (key === "date.ntp") root.sh("timedatectl set-ntp " + root.o.date.ntp)
      if (key === "date.zone") root.sh("timedatectl set-timezone " + root.q(root.o.date.zone))
    }
  }

  // ---- lists for the settings dropdowns ----
  property var icons: []
  property var cursors: []
  property var zones: []
  readonly property var fonts: Qt.fontFamilies().filter((f) => !f.startsWith("Material Symbols")).map((f) => [f, f])
  // Icon for a window class. Reading the list first makes it update once the apps have loaded.
  // Some apps put spaces in their window class where the desktop file has dashes.
  function entryFor(cls) { return DesktopEntries.applications.values.length && cls ? DesktopEntries.heuristicLookup(cls) ?? DesktopEntries.heuristicLookup(cls.toLowerCase().replace(/ /g, "-")) : null }
  function iconFor(cls) { return entryFor(cls)?.icon ?? "" }
  // A symbol for the kind of app this is, for the bar's workspaces and window title.
  readonly property var kinds: [["WebBrowser", "public"], ["TerminalEmulator", "terminal"], ["FileManager", "folder"], ["InstantMessaging", "chat"], ["Chat", "chat"], ["Email", "mail"], ["IDE", "code"], ["TextEditor", "edit_note"], ["Development", "code"],
    ["Game", "sports_esports"], ["Music", "music_note"], ["Player", "movie"], ["Video", "movie"], ["Audio", "graphic_eq"], ["AudioVideo", "movie"], ["Graphics", "palette"], ["Office", "description"], ["Settings", "settings"], ["Monitor", "monitoring"], ["Network", "language"], ["System", "settings"], ["Utility", "build"]]
  function symbolFor(cls) {
    const cats = entryFor(cls)?.categories ?? []
    return kinds.find((k) => cats.includes(k[0]))?.[1] ?? "web_asset"
  }
  function apps(cat) { return DesktopEntries.applications.values.filter((e) => e.categories.includes(cat) && !e.noDisplay).map((e) => [e.id + ".desktop", e.name]) }
  function options(src) {
    switch (src) {
      case "fonts": return fonts
      case "icons": return icons
      case "zones": return zones
      case "layouts": return Schema.LAYOUTS
      case "layouts2": return [["", "None"]].concat(Schema.LAYOUTS.filter((l) => l[0] !== o.keyboard.layout))
      case "corners": return [["", "Nothing"]].concat(Schema.ACTIONS.filter((a) => a.ipc || a.app || a.cmd).map((a) => [a.a, a.n]))
      case "browsers": return apps("WebBrowser")
      case "files": return apps("FileManager")
      case "editors": return apps("TextEditor")
    }
    return []
  }
  function refreshLists() { listProc.running = true }
  Process {
    id: listProc
    running: true
    command: ["sh", "-c", `{ for d in "$HOME/.icons" "$HOME/.local/share/icons" /usr/share/icons; do for t in "$d"/*/; do [ -d "$t" ] || continue; n=$(basename "$t"); if [ -d "$t"cursors ]; then f=; for c in left_ptr default arrow pointer; do if [ -f "$t"cursors/"$c" ]; then f="$t"cursors/"$c"; break; fi; done; printf 'c %s\\t%s\\n' "$n" "$f"; fi; grep -qs '^Directories=.' "$t"index.theme && printf 'i %s\\n' "$n"; done; done; timedatectl list-timezones 2>/dev/null | sed 's/^/z /'; } | awk -F '\\t' '!seen[$1]++' | sort -t "$(printf '\\t')" -k1,1`]
    stdout: StdioCollector { onStreamFinished: {
      const by = (p) => text.split("\n").filter((l) => l.startsWith(p + " ")).map((l) => { const v = l.slice(2).split("\t"); return v.length > 1 ? [v[0], v[0], v[1]] : [v[0], v[0]] })
      root.icons = by("i"); root.cursors = by("c"); root.zones = by("z")
    } }
  }
}
