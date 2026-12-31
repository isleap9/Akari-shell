import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell.Io
import Quickshell.Services.UPower
import qs.core
import qs.services
import qs.ui

// The Performance tab of the frame's dashboard.
Item {
  required property var bar
  component Box: Rectangle { radius: 28; color: Theme.card }
  component Mid: Say { horizontalAlignment: Text.AlignHCenter }
  component Hero: Box {
    id: hero
    property string icon
    property string label
    property string sub
    property real use: 0
    property real temp: NaN
    property color ink
    implicitHeight: 148
    Turn { id: ring; x: 16; y: 16; size: 48; line: 4; gap: 4; value: hero.use; color: hero.ink; Icon { anchors.centerIn: parent; name: hero.icon; size: 24; color: hero.ink } }
    Column {
      anchors { left: ring.right; leftMargin: 16; right: burst.left; rightMargin: 16; verticalCenter: ring.verticalCenter } spacing: 4
      Say { text: hero.label; pt: 16; weight: Font.Medium; color: hero.ink }
      Say { width: parent.width; text: hero.sub; color: Theme.dim }
    }
    Column {
      x: 20; anchors { bottom: parent.bottom; bottomMargin: 20 } spacing: 4
      Row { x: -4; spacing: 4; Icon { name: hero.temp > 90 ? "thermometer_alert" : "thermometer"; on: true; size: 24; color: hero.temp > 90 ? Theme.bad : hero.ink } Say { anchors.verticalCenter: parent.verticalCenter; text: isNaN(hero.temp) ? "--" : Math.round(hero.temp) + "°C"; pt: 14 } }
      Item {
        width: 200; height: 8
        readonly property real part: Math.max(0.04, Math.min(1, (hero.temp || 0) / 100))
        Rectangle { id: hot; width: parent.width * parent.part; height: 8; radius: 4; color: hero.ink; Behavior on width { Move { base: 440 } } }
        Rectangle { anchors { left: hot.right; leftMargin: 4; right: parent.right } height: 8; radius: 4; color: Theme.secondC; Rectangle { width: 4; height: 4; radius: 2; anchors { right: parent.right; rightMargin: 2; verticalCenter: parent.verticalCenter } color: hero.ink } }
      }
    }
    Form {
      id: burst
      anchors { right: parent.right; bottom: parent.bottom; margins: 12 } size: 100; color: Theme.secondC
      kind: hero.use >= 0.8 ? "softburst" : hero.use >= 0.4 ? "sunny" : "cookie4"
      Say { anchors { bottom: parent.top; horizontalCenter: parent.horizontalCenter } text: "Usage"; color: Theme.dim }
      Say { anchors.centerIn: parent; text: Math.round(hero.use * 100) + "%"; pt: 21; weight: Font.Medium; color: hero.ink }
    }
  }
  component Line2: RowLayout { id: l2; property string icon; property string label; property string value; property color ink: Theme.dim; property bool strong: true; Layout.fillWidth: true; spacing: 8; Icon { name: l2.icon; size: 24; color: l2.ink } Say { Layout.fillWidth: true; text: l2.label; color: Theme.dim } Say { text: l2.value; pt: l2.strong ? 14 : 12; weight: l2.strong ? Font.Medium : Font.Normal; color: l2.ink } }
  id: pf
  readonly property bool hasGpu: Perf.v.gpu !== undefined || !Perf.v.memt
  readonly property bool cpuOn: Cfg.o.dashboard.performance.showCpu
  readonly property bool gpuOn: Cfg.o.dashboard.performance.showGpu && hasGpu
  readonly property bool storageOn: Cfg.o.dashboard.performance.showStorage
  readonly property bool networkOn: Cfg.o.dashboard.performance.showNetwork
  readonly property bool memoryOn: Cfg.o.dashboard.performance.showMemory
  readonly property bool batteryOn: Cfg.o.dashboard.performance.showBattery && (UPower.displayDevice?.isLaptopBattery ?? false)
  readonly property bool topOn: cpuOn || gpuOn
  readonly property bool bottomOn: storageOn || networkOn || memoryOn
  readonly property bool any: topOn || bottomOn || batteryOn
  readonly property int procRows: Math.max(1, Math.min(6, Perf.tasks.length))
  readonly property int procH: 80 + procRows * 28
  readonly property int leftH: (topOn ? 148 : 0) + (bottomOn ? 220 : 0) + procH + 12 * ((topOn ? 1 : 0) + (bottomOn ? 1 : 0))
  readonly property real mainWidth: 957
  implicitWidth: mainWidth + (batteryOn ? 162 : 0)
  implicitHeight: leftH
  property int armedPid: 0
  property string armedStart: ""
  property bool armedForce: false
  property real now: Date.now()
  property var terms: ({})             // "pid:start" -> { at, phase: "term" | "kill" }
  property string note: ""
  function taskKey(t) { return t.pid + ":" + t.start }
  function endTask(t, force) {
    if (send.running) return
    if (pf.armedPid === t.pid && pf.armedStart === t.start && pf.armedForce === force) {
      pf.armedPid = 0; pf.armedStart = ""; pf.armedForce = false; armTimer.stop()
      send.task = t; send.force = force
      send.command = ["sh", "-c", send.endScript, "sh", String(t.pid), String(t.start), force ? "KILL" : "TERM"]
      send.running = true
    } else {
      pf.armedPid = t.pid; pf.armedStart = t.start; pf.armedForce = force; pf.note = ""
      armTimer.restart()
    }
  }
  Timer { id: armTimer; interval: 3000; onTriggered: { pf.armedPid = 0; pf.armedStart = ""; pf.armedForce = false } }
  Timer { interval: 250; repeat: true; running: Object.keys(pf.terms).length > 0; onTriggered: pf.now = Date.now() }
  Connections {
    target: Perf
    function onTasksChanged() {
      const alive = {}
      for (const t of Perf.tasks) alive[pf.taskKey(t)] = true
      const next = {}
      let gone = false
      for (const k in pf.terms) { if (alive[k]) next[k] = pf.terms[k]; else gone = true }
      if (gone) pf.terms = next
    }
  }
  Process {
    id: send
    property var task: null
    property bool force: false
    // Verify the PID still has the same start time and owner, then signal it.
    readonly property string endScript: `
pid=$1; start=$2; sig=$3
case "$sig" in TERM|KILL) ;; *) exit 4 ;; esac
[ -r "/proc/$pid/stat" ] || exit 2
owner=$(stat -c %u "/proc/$pid" 2>/dev/null) || exit 2
[ "$owner" = "$(id -u)" ] || exit 3
comm=$(cat "/proc/$pid/comm" 2>/dev/null) || exit 2
[ -n "$comm" ] || exit 2
case "$comm" in
  Hyprland|hyprland|.Hyprland-wrapp|start-hyprland|quickshell|qs|systemd|systemd*|'(sd-pam)'|dbus-daemon|dbus-daemon*|dbus-broker|dbus-broker*|pipewire|pipewire*|wireplumber|wireplumber*|Xwayland|hyprlock|hyprlock*|hypridle|hypridle*|hyprsunset|hyprsunset*|xdg-desktop-por*|xdg-document-po*|xdg-permission-*) exit 3 ;;
esac
line=$(cat "/proc/$pid/stat" 2>/dev/null) || exit 2
rest=$(printf '%s\\n' "$line" | sed 's/^.*) //')
[ "$rest" != "$line" ] || exit 2
state=$(printf '%s\\n' "$rest" | cut -d' ' -f1)
now=$(printf '%s\\n' "$rest" | cut -d' ' -f20)
[ "$state" != Z ] || exit 2
[ "$now" = "$start" ] || exit 2
kill -s "$sig" "$pid" 2>/dev/null || exit 4
exit 0
`
    command: []
    onExited: (code) => {
      const t = send.task
      if (!t) return
      send.task = null
      if (code === 0) {
        pf.note = ""
        const next = Object.assign({}, pf.terms)
        next[pf.taskKey(t)] = { at: Date.now(), phase: send.force ? "kill" : "term" }
        pf.terms = next
        pf.now = Date.now()
      } else if (code === 2) pf.note = "That process is already gone or has changed."
      else if (code === 3) pf.note = "That process is part of the session and can't be ended."
      else pf.note = "Couldn't end " + t.name + "."
    }
  }
  Component.onCompleted: Perf.users++
  Component.onDestruction: Perf.users--
  property string chip: ""
  property var disks: []
  property int disk: 0
  readonly property var d: disks[disk] ?? null
  FileView { path: "/proc/cpuinfo"; onLoaded: pf.chip = (/model name\s*:\s*(.*)/.exec(text())?.[1] ?? "").replace(/\((R|TM)\)|CPU|Processor|\d+-Core|@.*/g, "").replace(/\s+/g, " ").trim() }
  Process {
    running: true; command: ["df", "-B1", "--output=source,used,size,target", "-x", "tmpfs", "-x", "devtmpfs", "-x", "efivarfs", "-x", "overlay"]
    stdout: StdioCollector { onStreamFinished: { const seen = {}; pf.disks = text.trim().split("\n").slice(1).map((l) => l.trim().split(/\s+/)).filter((f) => f[0].startsWith("/dev/") && !f[3].startsWith("/boot") && !seen[f[0]] && (seen[f[0]] = 1)).map((f) => ({ used: +f[1], size: +f[2], at: f.slice(3).join(" ") })) } }
  }
  function size(b) { return b >= 1099511627776 ? (b / 1099511627776).toFixed(1) + " TiB" : b >= 1073741824 ? (b / 1073741824).toFixed(1) + " GiB" : b >= 1048576 ? (b / 1048576).toFixed(1) + " MiB" : Math.round(b / 1024) + " KiB" }
  function pair(a, b) { const x = pf.size(b).split(" "), k = { TiB: 1099511627776, GiB: 1073741824, MiB: 1048576, KiB: 1024 }[x[1]]; return (a / k).toFixed(1) + " / " + x[0] + " " + x[1] }
  Column {
    visible: !pf.any
    anchors.centerIn: parent; spacing: 8
    Icon { anchors.horizontalCenter: parent.horizontalCenter; name: "tune"; size: 96; color: Theme.dim }
    Mid { anchors.horizontalCenter: parent.horizontalCenter; text: "No widgets enabled"; pt: 22; weight: Font.Medium }
    Mid { anchors.horizontalCenter: parent.horizontalCenter; text: "Enable widgets in the dashboard settings"; pt: 14; color: Theme.dim }
  }
  RowLayout {
    anchors.fill: parent
    spacing: 12
    ColumnLayout {
      Layout.fillWidth: true; Layout.fillHeight: true
      Layout.preferredWidth: pf.mainWidth
      spacing: 12
      RowLayout {
        visible: pf.topOn
        Layout.fillWidth: true; Layout.preferredHeight: 148
        spacing: 12
        Hero { visible: pf.cpuOn; Layout.fillWidth: true; Layout.preferredWidth: (pf.mainWidth - 12) / 2; Layout.preferredHeight: 148; icon: "memory"; label: "CPU"; sub: pf.chip; use: Perf.num("cpu") / 100; temp: Perf.v.ctemp ?? NaN; ink: Theme.accent }
        Hero { visible: pf.gpuOn; Layout.fillWidth: true; Layout.preferredWidth: (pf.mainWidth - 12) / 2; Layout.preferredHeight: 148; icon: "desktop_windows"; label: "GPU"; sub: Perf.v.gname ?? "Detecting GPU..."; use: Perf.num("gpu") / 100; temp: Perf.v.gtemp ?? NaN; ink: Theme.second }
      }
      RowLayout {
        visible: pf.bottomOn
        Layout.fillWidth: true; Layout.preferredHeight: 220
        spacing: 12
        Box {
          id: storageCard
          visible: pf.storageOn
          Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 359; Layout.minimumWidth: 359; Layout.preferredHeight: 220
          radius: 48
          Turn {
            id: store
            x: 28; y: 20; size: 127; from: -225; sweep: 270; color: Theme.second; value: pf.d ? pf.d.used / Math.max(1, pf.d.size) : 0
            Column {
              anchors.centerIn: parent
              Icon { anchors.horizontalCenter: parent.horizontalCenter; name: "hard_drive"; size: 24; color: Theme.second }
              Mid { anchors.horizontalCenter: parent.horizontalCenter; text: Math.round(store.value * 100) + "%"; pt: 20; weight: Font.Medium; color: Theme.second }
              Mid { anchors.horizontalCenter: parent.horizontalCenter; text: "Used"; color: Theme.dim }
            }
          }
          Column { x: 171; anchors.verticalCenter: store.verticalCenter; spacing: 4; Say { text: "Storage"; pt: 16; weight: Font.Medium } Say { width: 170; text: pf.d ? pf.pair(pf.d.used, pf.d.size) : "No disks detected"; pt: 15; color: Theme.second } }
          Split { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 18 } icon: "storage"; text: pf.d?.at ?? "No disks"; least: 180; enabled: pf.disks.length > 0; items: pf.disks.map((x, i) => [i === pf.disk ? "check" : "storage", x.at, () => pf.disk = i, i === pf.disk]); onClicked: { Sys.sh("xdg-open " + Sys.q(pf.d.at)); bar.close() } }
        }
        Box {
          id: networkCard
          visible: pf.networkOn
          Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 390; Layout.minimumWidth: 300; Layout.preferredHeight: 220
          ColumnLayout {
            anchors { fill: parent; margins: 16; bottomMargin: 12 } spacing: 0
            RowLayout { spacing: 8; Icon { name: "swap_vert"; size: 24; color: Theme.accent } Say { text: "Network"; pt: 16; weight: Font.Medium } }
            Item {
              id: plot
              Layout.fillWidth: true; Layout.fillHeight: true; Layout.topMargin: 8; Layout.bottomMargin: 8
              readonly property real most: Math.max(1024, ...(Perf.past.down ?? []), ...(Perf.past.up ?? []))
              function line(list, shut) { const n = list.length, out = []; if (n < 2) return out; for (let i = 0; i < n; i++) out.push(Qt.point(width - (n - 1 - i) * width / 49, height - 2 - (height - 4) * list[i] / most)); if (shut) { out.push(Qt.point(width, height)); out.push(Qt.point(out[0].x, height)) } return out }
              Say { visible: (Perf.past.down ?? []).length < 2; anchors.centerIn: parent; text: "Collecting data..."; color: Theme.line }
              Shape {
                anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
                ShapePath { strokeWidth: -1; fillColor: Theme.tint(Theme.second, 0.15); PathPolyline { path: plot.line(Perf.past.up ?? [], true) } }
                ShapePath { strokeWidth: -1; fillColor: Theme.tint(Theme.third, 0.2); PathPolyline { path: plot.line(Perf.past.down ?? [], true) } }
                ShapePath { strokeWidth: 2; strokeColor: Theme.second; fillColor: "transparent"; joinStyle: ShapePath.RoundJoin; PathPolyline { path: plot.line(Perf.past.up ?? [], false) } }
                ShapePath { strokeWidth: 2; strokeColor: Theme.third; fillColor: "transparent"; joinStyle: ShapePath.RoundJoin; PathPolyline { path: plot.line(Perf.past.down ?? [], false) } }
              }
            }
            Line2 { icon: "download"; label: "Download"; value: pf.size(Perf.num("down")) + "/s"; ink: Theme.third }
            Line2 { icon: "upload"; label: "Upload"; value: pf.size(Perf.num("up")) + "/s"; ink: Theme.second }
            Line2 { icon: "history"; label: "Total"; strong: false; value: "↓" + pf.size(Perf.last?.net?.[0] ?? 0) + " ↑" + pf.size(Perf.last?.net?.[1] ?? 0) }
          }
        }
        Box {
          id: memoryCard
          visible: pf.memoryOn
          Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 184; Layout.minimumWidth: 170; Layout.preferredHeight: 220
          radius: 12
          Column {
            anchors.centerIn: parent; spacing: 4
            Row { x: -4; spacing: 8; Icon { name: "memory_alt"; on: true; size: 24; color: Theme.third } Say { text: "Memory"; pt: 16; weight: Font.Medium } }
            Item { width: 1; height: 8 }
            Turn {
              id: ram
              anchors.horizontalCenter: parent.horizontalCenter; size: 111; from: -225; sweep: 270; color: Theme.third; value: Perf.num("mem") / Math.max(1, Perf.num("memt"))
              Column { anchors { centerIn: parent; verticalCenterOffset: 4 } Mid { anchors.horizontalCenter: parent.horizontalCenter; text: Math.round(ram.value * 100) + "%"; pt: 20; weight: Font.Medium; color: Theme.third } Mid { anchors.horizontalCenter: parent.horizontalCenter; text: "Used"; color: Theme.dim } }
            }
            Mid { anchors.horizontalCenter: parent.horizontalCenter; text: pf.pair(Perf.num("mem"), Math.max(1024, Perf.num("memt"))); pt: 14 }
          }
        }
      }
      Box {
        id: procCard
        Layout.fillWidth: true; Layout.preferredWidth: pf.mainWidth; Layout.preferredHeight: pf.procH
        ColumnLayout {
          anchors { fill: parent; margins: 14 } spacing: 4
          RowLayout {
            Layout.fillWidth: true; spacing: 8
            Icon { name: "list"; size: 24; color: Theme.accent }
            Say { Layout.fillWidth: true; text: "Busiest processes"; pt: 16; weight: Font.Medium }
          }
          Say {
            Layout.fillWidth: true; maximumLineCount: 1
            text: pf.note || "Ending one asks it to quit first. Force ends only if it is still running."
            pt: 11; color: pf.note ? Theme.bad : Theme.dim
          }
          Column {
            Layout.fillWidth: true; Layout.fillHeight: true; spacing: 2
            Say { visible: !Perf.tasks.length; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: "Looking…"; color: Theme.dim }
            Repeater {
              model: Perf.tasks
              RowLayout {
                id: task
                required property var modelData
                required property int index
                readonly property string key: modelData.pid + ":" + modelData.start
                readonly property var state: pf.terms[key] ?? null
                readonly property bool force: !!state && state.phase === "term" && pf.now >= state.at + 1000 && Perf.stamp >= state.at + 1000
                readonly property bool busy: !!state && (state.phase === "kill" || (state.phase === "term" && !force))
                readonly property bool armed: pf.armedPid === modelData.pid && pf.armedStart === modelData.start && pf.armedForce === force
                width: parent.width; height: 26; spacing: 8
                Say { Layout.fillWidth: true; text: task.modelData.name; pt: 12; maximumLineCount: 1 }
                Say { text: "#" + task.modelData.pid; pt: 10; color: Theme.dim }
                Say { text: Math.round(task.modelData.cpu) + "%"; pt: 11; color: Theme.accent; horizontalAlignment: Text.AlignRight; Layout.preferredWidth: 36 }
                Say { text: pf.size(task.modelData.mem); pt: 10; color: Theme.dim; horizontalAlignment: Text.AlignRight; Layout.preferredWidth: 68 }
                Pad {
                  pt: 10; pad: 3; size: 16
                  text: task.busy ? (task.state.phase === "kill" ? "Ending…" : "Stopping…") : task.armed ? "Confirm" : task.force ? "Force end" : "End"
                  enabled: !task.busy && !send.running
                  fill: task.armed || task.force ? Theme.badC : Theme.secondC
                  ink: task.armed || task.force ? Theme.badInk : Theme.secondInk
                  Accessible.name: (task.force ? "Force end " : "End ") + task.modelData.name
                  onClicked: pf.endTask(task.modelData, task.force)
                }
              }
            }
          }
        }
      }
    }
    Box {
      id: batteryCard
      visible: pf.batteryOn
      Layout.preferredWidth: 150; Layout.minimumWidth: 150; Layout.fillHeight: true
      clip: true
      readonly property var bat: UPower.displayDevice
      readonly property real level: Math.max(0, Math.min(1, bat?.percentage ?? 0))
      readonly property bool charging: [UPowerDeviceState.Charging, UPowerDeviceState.FullyCharged, UPowerDeviceState.PendingCharge].includes(bat?.state)
      readonly property string status: {
        if (bat?.state === UPowerDeviceState.FullyCharged) return "Full"
        if (charging) return "Charging"
        const s = bat?.timeToEmpty ?? 0
        if (!s) return "..."
        const hr = Math.floor(s / 3600), min = Math.floor((s % 3600) / 60)
        return hr > 0 ? hr + "h " + min + "m" : min + "m"
      }
      Rectangle {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: parent.height * batteryCard.level
        radius: 28
        color: Theme.secondC
        Behavior on height { Move { base: 440 } }
      }
      ColumnLayout {
        anchors.fill: parent; anchors.margins: 16; spacing: 0
        Icon { name: batteryCard.charging ? "battery_charging_full" : "battery_full"; on: true; size: 32; color: Theme.second }
        Say { text: "Battery"; pt: 16; weight: Font.Medium }
        Item { Layout.fillHeight: true }
        Say { Layout.alignment: Qt.AlignRight; text: batteryCard.status; color: Theme.dim; pt: 11 }
        Say { Layout.alignment: Qt.AlignRight; text: Math.round(batteryCard.level * 100) + "%"; pt: 24; weight: Font.DemiBold; color: Theme.second }
      }
    }
  }
}
