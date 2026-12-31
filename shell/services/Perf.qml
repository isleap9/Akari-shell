pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Detailed system numbers. Only measured while the Performance tab is open.
Singleton {
  id: root
  property int users: 0
  property var v: ({})            // cpu, ctemp, mem, memt, gpu, gtemp, vram, vramt, gname, watt, disk, diskt, down, up
  property var past: ({ cpu: [], mem: [], gpu: [], down: [], up: [] })
  property var procs: []          // [{ name, cpu, mem, pids, mine }]
  property var tasks: []          // busiest endable processes of this user: [{ pid, name, cpu, mem, start }]
  property real stamp: 0          // when tasks was last measured
  // Ending one of these would end your session or break it.
  readonly property var keep: ["Hyprland", "hyprland", ".Hyprland-wrapp", "start-hyprland", "quickshell", "qs", "systemd", "(sd-pam)", "dbus-daemon", "dbus-broker", "dbus-broker-lau", "pipewire", "pipewire-pulse", "wireplumber", "Xwayland", "hyprlock", "hypridle", "hyprsunset"]
  function guarded(name) {
    if (keep.includes(name)) return true
    return /^(Hyprland|\.Hyprland|start-hyprland|quickshell|systemd|\(sd-pam\)|dbus-daemon|dbus-broker|pipewire|wireplumber|Xwayland|hyprlock|hypridle|hyprsunset|xdg-desktop-por|xdg-document-po|xdg-permission-)/.test(name) || name === "qs"
  }
  property var last: null
  function num(k) { return Number(v[k] ?? 0) }
  function rate(b) { return b > 1048576 ? (b / 1048576).toFixed(1) + " MB/s" : Math.round(b / 1024) + " KB/s" }
  Timer { interval: 1500; repeat: true; triggeredOnStart: true; running: root.users > 0; onTriggered: if (!probe.running) probe.running = true }
  Process {
    id: probe
    command: ["sh", "-c", `
awk '/^cpu /{print "stat|" $5+$6 "|" $2+$3+$4+$5+$6+$7+$8+$9}' /proc/stat
awk '/MemTotal/{t=$2}/MemAvailable/{a=$2}END{print "mem|" (t-a)*1024; print "memt|" t*1024}' /proc/meminfo
for h in /sys/class/hwmon/hwmon*; do case "$(cat $h/name)" in k10temp|coretemp|zenpower) echo "ctemp|$(($(cat $h/temp1_input)/1000))"; break;; esac; done
if gpu_out=$(nvidia-smi --query-gpu=utilization.gpu,temperature.gpu,memory.used,memory.total,power.draw,name --format=csv,noheader,nounits 2>/dev/null) && [ -n "$gpu_out" ]; then printf '%s\\n' "$gpu_out" | head -1 | awk -F', ' '{print "gpu|" $1 "\\ngtemp|" $2 "\\nvram|" $3*1048576 "\\nvramt|" $4*1048576 "\\nwatt|" $5 "\\ngname|" $6}'
else for g in /sys/class/drm/card*/device; do [ -r "$g/gpu_busy_percent" ] || continue; echo "gpu|$(cat "$g/gpu_busy_percent")"; [ -r "$g/mem_info_vram_used" ] && echo "vram|$(cat "$g/mem_info_vram_used")"; [ -r "$g/mem_info_vram_total" ] && echo "vramt|$(cat "$g/mem_info_vram_total")"; for t in "$g"/hwmon/hwmon*/temp1_input; do [ -r "$t" ] && echo "gtemp|$(($(cat "$t")/1000))"; done; case "$(cat "$g/vendor" 2>/dev/null)" in 0x10de) echo "gname|NVIDIA graphics";; 0x1002) echo "gname|AMD graphics";; 0x8086) echo "gname|Intel graphics";; *) echo "gname|Graphics";; esac; break; done; fi
df -B1 --output=used,size / | awk 'NR==2{print "disk|" $1 "\\ndiskt|" $2}'
awk 'NR>2{gsub(":"," "); if ($1!="lo" && $1 !~ /^(docker|veth|br-|virbr)/){r+=$2;t+=$10}}END{print "net|" r "|" t}' /proc/net/dev
echo "me|$(id -u)"
stat -c 'u|%u|%n' /proc/[0-9]* 2>/dev/null
cat /proc/[0-9]*/stat 2>/dev/null | awk '{a=index($0,"("); b=match($0,/\\)[^)]*$/); split(substr($0,b+2),f," "); if (f[22]>0) print "p|" substr($0,1,a-2) "|" f[12]+f[13] "|" f[22]*4096 "|" f[20] "|" substr($0,a+1,b-a-1)}'
`]
    stdout: StdioCollector { onStreamFinished: root.read(text) }
  }
  function read(text) {
    const n = {}, ps = {}, t = Date.now()
    const who = {}, ticks = {}
    for (const l of text.split("\n")) {
      const f = l.split("|")
      if (f[0] === "u") who[f[2].slice(6)] = f[1]
      else if (f[0] === "p") ps[f[1]] = { t: +f[2], mem: +f[3], start: f[4], name: f.slice(5).join("|") }
      else if (f[0] === "stat") n.stat = [+f[1], +f[2]]
      else if (f[0] === "net") n.net = [+f[1], +f[2]]
      else if (f[1] !== undefined) n[f[0]] = f[1] === "" || isNaN(f[1]) ? f[1] : +f[1]
    }
    // One line per app: its processes added up. CPU is the share of the whole processor since the last look.
    const apps = {}, span = last ? Math.max(1, n.stat[1] - last.stat[1]) : 1, mineTasks = []
    for (const pid in ps) {
      const p = ps[pid], cpu = last?.ticks[pid] !== undefined ? 100 * Math.max(0, p.t - last.ticks[pid]) / span : 0
      const a = apps[p.name] = apps[p.name] ?? { name: p.name, cpu: 0, mem: 0, pids: [], mine: !guarded(p.name) }
      ticks[pid] = p.t; a.cpu += cpu
      a.mem += p.mem; a.pids.push(pid); if (who[pid] !== String(n.me)) a.mine = false
      if (who[pid] === String(n.me) && !guarded(p.name)) mineTasks.push({ pid: +pid, name: p.name, cpu: cpu, mem: p.mem, start: p.start })
    }
    if (last) {
      const dt = Math.max(0.2, (t - last.t) / 1000), all = n.stat[1] - last.stat[1]
      n.cpu = all > 0 ? Math.round(100 * (1 - (n.stat[0] - last.stat[0]) / all)) : num("cpu")
      n.down = Math.max(0, (n.net[0] - last.net[0]) / dt); n.up = Math.max(0, (n.net[1] - last.net[1]) / dt)
      const add = (k, x) => (past[k] ?? []).concat([x]).slice(-50)
      past = { cpu: add("cpu", n.cpu / 100), mem: add("mem", n.mem / n.memt), gpu: add("gpu", (n.gpu ?? 0) / 100), down: add("down", n.down), up: add("up", n.up) }
      v = n
    } else soon.restart()
    last = { t: t, stat: n.stat, net: n.net, ticks: ticks }
    procs = Object.values(apps).sort((a, b) => Math.round(b.cpu) - Math.round(a.cpu) || b.mem - a.mem).slice(0, 14)
    tasks = mineTasks.sort((a, b) => Math.round(b.cpu) - Math.round(a.cpu) || b.mem - a.mem).slice(0, 6)
    stamp = t
  }
  Timer { id: soon; interval: 350; onTriggered: if (root.users > 0) probe.running = true }
}
