pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import qs.core

// Plays through several outputs at once. together.sh joins them in an output of its own, outside the shell, so sound goes on
// while the shell restarts. What should be there follows from the settings; this only makes it so.
// Each output keeps its own volume, and the joint one turns them all up or down.
Singleton {
  id: root
  readonly property bool on: Cfg.o.sound.together
  // The chosen ones, also those that are unplugged now: { n: node name, l: what it is called }
  readonly property var outs: Cfg.o.sound.outs.filter((x) => x && typeof x.n === "string" && x.n)
  // EasyEffects plays into the joint output itself, so with it in there sound would go round in circles.
  readonly property var choices: Sys.sinks.filter((s) => s.name !== "easyeffects_sink")
  readonly property var here: choices.filter((s) => has(s))
  readonly property var away: outs.filter((x) => !Sys.sinks.some((s) => s.name === x.n))
  // Its name says which outputs are in it, so a shell that starts sees whether it still fits.
  readonly property string want: on && outs.length > 1 && here.length ? "akari-together-" + Qt.md5(outs.map((x) => x.n).sort().join("\n")).slice(0, 10) : ""
  readonly property var joint: Sys.joints.find((n) => n.name === want) ?? null
  readonly property bool active: !!joint && Sys.sink === joint
  function has(s) { return outs.some((x) => x.n === s.name) }
  // Also just after switching off: their volumes still have to be set then.
  PwObjectTracker { objects: root.on || Sys.joints.length ? [...new Set(root.here.concat(root.parts, root.goal ?? [], Sys.joints))] : [] }
  // What was joined last, and what played before that. The settings may have forgotten it: one was unticked, or all were reset.
  property var joined: ({ outs: [], before: "" })
  readonly property var parts: choices.filter((s) => joined.outs.includes(s.name))
  readonly property string back: on && outs.length === 1 ? outs[0].n : Cfg.o.sound.before || joined.before
  readonly property var goal: Sys.sinks.find((s) => s.name === back) ?? null

  // ---- what the switch and the ticks do ----
  function toggle() {
    if (!on) {
      const now = choices.includes(Sys.sink) ? Sys.sink : null
      Cfg.set("sound.before", now?.name ?? "")
      // The ones from last time, if they can play together again and what you hear now is one of them.
      if (now && (here.length < 2 || !has(now))) Cfg.set("sound.outs", [entry(now)])
      Cfg.set("sound.together", true)
      return
    }
    Cfg.set("sound.together", false)
    const was = Sys.sinks.find((s) => s.name === Cfg.o.sound.before)
    if (!Sys.joints.length && was) Sys.useSink(was)
  }
  function entry(s) { return { n: s.name, l: Sys.nodeName(s) } }
  function tick(s) { if (!has(s)) Cfg.set("sound.outs", outs.concat([entry(s)])); else drop(s.name) }
  function drop(name) { if (outs.length > 1) Cfg.set("sound.outs", outs.filter((x) => x.n !== name)) }

  // ---- making it so ----
  readonly property bool set: Cfg.ready && Pipewire.ready
  property bool fresh: true            // the shell has just started: a script may have been cut off
  property int failed: 0
  onSetChanged: late.restart()
  onWantChanged: { failed = 0; late.restart() }
  readonly property string found: Sys.joints.map((n) => n.name).join()
  onFoundChanged: late.restart()
  Timer { id: late; interval: 400; onTriggered: root.settle() }
  function settle() {
    if (!set || job.running) return
    if (want) joined = { outs: outs.map((x) => x.n), before: Cfg.o.sound.before }
    const old = Sys.joints.find((n) => n.audio && n.ready)?.audio ?? null
    if (want) {
      if (!fresh && joint && Sys.joints.length === 1) return
      const all = old ? [old.volume, old.muted] : Cfg.o.sound.all
      run(["on", want, String(Math.max(0, Math.min(1.5, Number(all[0]) || 0))), all[1] ? "1" : "0"].concat(outs.map((x) => x.n)))
    } else if (Sys.joints.length) {
      const all = parts.length ? parts : here, to = back || (all[0]?.name ?? "")
      if (all.length && old) carry(old, all)
      run(["off", to])
    }
    fresh = false
  }
  // The outputs take over the joint volume, so nothing gets louder when it goes.
  function carry(old, all) {
    const v = old.volume, quiet = old.muted || v < 0.005
    if (v >= 0.005 && Math.abs(v - 1) > 0.004) for (const s of all) if (s.audio) s.audio.volume *= v
    // The one that plays next stays silent. While that one is away, it can be any of them.
    if (quiet) for (const s of goal ? [goal] : all) if (s.audio) s.audio.muted = true
    Cfg.set("sound.all", [1, false])
  }
  function run(args) { job.command = [Quickshell.shellDir + "/services/together.sh"].concat(args); job.running = true }
  Process {
    id: job
    onExited: (code) => {
      if (!code) { root.failed = 0; late.restart(); return }
      if (++root.failed < 3) { again.restart(); return }
      Cfg.set("sound.together", false)
      Sys.sh("notify-send -a Sound \"Couldn't join the outputs\" \"Sound plays through one output again\"")
    }
  }
  Timer { id: again; interval: 2000; onTriggered: root.settle() }

  // Its volume has to outlive a restart of the PC, because nothing else remembers it.
  readonly property string level: active && joint.audio ? joint.audio.volume.toFixed(3) + (joint.audio.muted ? "m" : "") : ""
  onLevelChanged: if (level) keep.restart()
  Timer { id: keep; interval: 1500; onTriggered: { const a = root.active ? root.joint.audio : null, now = a ? [Number(a.volume.toFixed(3)), a.muted] : null; if (now && JSON.stringify(now) !== JSON.stringify(Cfg.o.sound.all)) Cfg.set("sound.all", now) } }

  // Another program picked one output: that is what you want now.
  Timer { running: !!root.joint && !job.running && Sys.sinks.includes(Sys.sink); interval: 2500; onTriggered: { Cfg.set("sound.before", Sys.sink.name); Cfg.set("sound.together", false) } }
}
