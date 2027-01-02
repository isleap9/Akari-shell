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
// HyprConf.qml writes the first, AppFiles.qml what other apps read. When to write them is decided here.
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
  function hex(c) { return String(Qt.color(c)).slice(-6) }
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
  onGameChanged: HyprConf.write()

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

  // ---- what to redo when a setting changes ----
  readonly property string colors: Object.values(Theme.all).join()
  onColorsChanged: if (Cfg.ready) paint.restart()
  // At login the wallpaper may take a moment to read. Other apps shouldn't flash through the wrong colours meanwhile.
  property int waits: 0
  Timer { id: paint; interval: 600; onTriggered: { if (!Theme.ready && root.waits++ < 5) { restart(); return } AppFiles.writeApps(); root.writeLock(); root.writeLogin(); HyprConf.write() } }
  Timer { id: fontsT; interval: 500; onTriggered: { AppFiles.writeFonts(); AppFiles.writeApps(); root.writeLock() } }
  Timer { id: pointT; interval: 300; onTriggered: AppFiles.writePointer() }
  Timer { id: idleT; interval: 500; onTriggered: root.writeIdle() }
  Connections { target: Walls; function onStillChanged() { root.writeLock(); loginT.restart() } }
  Connections {
    target: Cfg
    function onReadyChanged() {
      HyprConf.write(); idleT.restart(); paint.restart(); root.refreshMonitors()
      AppFiles.writeXPointer()
      root.sh("xdg-mime default " + root.q(root.o.apps.files || "thunar.desktop") + " inode/directory")
      AppFiles.writeThunarBookmarks()
    }
    function onChanged(key) {
      if (!Cfg.ready) return
      const is = (p) => !key || key.startsWith(p)
      if (["win.", "mouse.", "touchpad.", "keyboard.", "pointer.", "displays.", "keys", "apps.", "sound.", "look.", "fonts.ui", "launcher.tap"].some(is)) HyprConf.write()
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
