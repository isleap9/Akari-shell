import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Services.UPower
import "Schema.js" as Schema

// The custom block at the top of a settings page.
Item {
  id: root
  readonly property var parts: ({ network, bluetooth, displays, sound, pointer, keybinds, fonts, themes, wallpaper, login, bar, dock, power, about, desktop, looks })
  component Head: Txt { Layout.topMargin: 12; Layout.leftMargin: 6; step: -1; weight: Font.Bold; color: Theme.accent }

  Component {
    id: network
    ColumnLayout {
      id: net
      spacing: 10
      property string asking: ""
      property bool failed: false
      Component.onCompleted: if (Net.wifi) Net.wifi.scannerEnabled = true
      Component.onDestruction: if (Net.wifi) Net.wifi.scannerEnabled = false
      Card {
        Line { title: "Wi-Fi"; hint: Net.wifi ? Net.label : "No Wi-Fi adapter found"; icon: Net.icon; Toggle { enabled: !!Net.wifi; opacity: enabled ? 1 : 0.4; on: Networking.wifiEnabled && !!Net.wifi; onToggled: Networking.wifiEnabled = !Networking.wifiEnabled } }
        Line { visible: Net.wired; title: "Wired"; hint: "Connected"; icon: "lan" }
      }
      Head { visible: nets.count > 0; text: "Networks" }
      Card {
        Repeater {
          id: nets
          model: ScriptModel { values: Net.wifi && Networking.wifiEnabled ? Net.wifi.networks.values.filter((n) => n.name).sort((a, b) => (b.connected - a.connected) || (b.known - a.known) || (b.signalStrength - a.signalStrength)) : [] }
          Line {
            id: ap
            required property var modelData
            readonly property bool open: modelData.security === WifiSecurityType.Open || modelData.security === WifiSecurityType.Owe
            title: modelData.name; icon: Net.bars(modelData.signalStrength)
            hint: net.asking === modelData.name && net.failed ? "That didn't work. Check the password and try again" : modelData.stateChanging ? "Working…" : modelData.connected ? "Connected" : modelData.known ? "Saved" : open ? "Open" : "Secured"
            Connections { target: ap.modelData; ignoreUnknownSignals: true; function onConnectionFailed(reason) { net.asking = ap.modelData.name; net.failed = true } }
            Field { id: psk; visible: net.asking === ap.modelData.name; secret: true; hint: "Password"; implicitWidth: 200; input.Keys.onReturnPressed: joinBtn.clicked() }
            Btn { visible: ap.modelData.known && !ap.modelData.connected; h: 36; flat: true; text: "Forget"; onClicked: ap.modelData.forget() }
            Btn {
              id: joinBtn
              h: 36; on: psk.visible; text: ap.modelData.connected ? "Disconnect" : "Connect"
              onClicked: {
                const n = ap.modelData
                net.failed = false
                if (n.connected) n.disconnect()
                else if (psk.visible) { n.connectWithPsk(psk.text); net.asking = "" }
                else if (n.known || ap.open) n.connect()
                else { net.asking = n.name; psk.input.forceActiveFocus() }
              }
            }
          }
        }
      }
      Btn { icon: "settings_ethernet"; text: "Advanced connections"; onClicked: Sys.sh("nm-connection-editor") }
    }
  }

  Component {
    id: bluetooth
    ColumnLayout {
      id: bt
      readonly property var a: Bluetooth.defaultAdapter
      spacing: 10
      Component.onDestruction: if (a?.discovering) a.discovering = false
      Card {
        Line { title: "Bluetooth"; hint: bt.a ? bt.a.name : "No Bluetooth adapter found"; icon: "bluetooth"; Toggle { enabled: !!bt.a; opacity: enabled ? 1 : 0.4; on: bt.a?.enabled ?? false; onToggled: bt.a.enabled = !bt.a.enabled } }
        Line { visible: bt.a?.enabled ?? false; title: "Visible to other devices"; Toggle { on: bt.a?.discoverable ?? false; onToggled: bt.a.discoverable = !bt.a.discoverable } }
        Line { visible: bt.a?.enabled ?? false; title: "Look for new devices"; Toggle { on: bt.a?.discovering ?? false; onToggled: bt.a.discovering = !bt.a.discovering } }
      }
      Head { visible: devs.count > 0; text: "Devices" }
      Card {
        Repeater {
          id: devs
          model: ScriptModel { values: bt.a?.enabled ? Bluetooth.devices.values.filter((d) => d.name).sort((x, y) => (y.connected - x.connected) || (y.paired - x.paired)) : [] }
          Line {
            required property var modelData
            title: modelData.name
            hint: modelData.pairing ? "Pairing…" : modelData.connected ? "Connected" + (modelData.batteryAvailable ? " · " + Math.round(modelData.battery * 100) + "%" : "") : modelData.paired ? "Saved" : "New"
            icon: modelData.icon.includes("audio") ? "headphones" : modelData.icon.includes("gaming") ? "sports_esports" : modelData.icon.includes("mouse") ? "mouse" : modelData.icon.includes("keyboard") ? "keyboard" : modelData.icon.includes("phone") ? "smartphone" : "bluetooth"
            Btn { visible: modelData.paired; h: 36; flat: true; text: "Forget"; onClicked: modelData.forget() }
            Btn { h: 36; text: modelData.connected ? "Disconnect" : modelData.paired ? "Connect" : "Pair"; onClicked: modelData.connected ? modelData.disconnect() : modelData.paired ? modelData.connect() : modelData.pair() }
          }
        }
      }
    }
  }

  // Changes are tried for 15 seconds, then undone unless you keep them.
  Component {
    id: displays
    ColumnLayout {
      id: dp
      spacing: 10
      property var draft: ({})
      property string sel: ""
      property var before: null
      property int secs: 0
      readonly property var mons: Sys.monitors
      readonly property var m: mons.find((x) => x.name === sel) ?? null
      readonly property var d: draft[sel] ?? null
      readonly property bool dirty: JSON.stringify(draft) !== JSON.stringify(live())
      Component.onCompleted: { Sys.refreshMonitors(); sync() }
      onMonsChanged: if (!secs) sync()
      function live() {
        const out = {}
        for (const x of mons) out[x.name] = { mode: x.width + "x" + x.height + "@" + x.refreshRate.toFixed(2), scale: x.scale || 1, transform: x.transform, x: x.x, y: x.y, off: !!x.disabled }
        return out
      }
      function sync() { draft = live(); if (!m && mons.length) sel = (mons.find((x) => x.focused) ?? mons[0]).name }
      function edit(k, v) { const n = Object.assign({}, draft); n[sel] = Object.assign({}, n[sel]); n[sel][k] = v; draft = n }
      function sizeOf(e) { const p = (e?.mode ?? "1920x1080@60").split(/[x@]/).map(Number), t = (e?.transform ?? 0) % 2; return { w: (t ? p[1] : p[0]) / (e?.scale || 1), h: (t ? p[0] : p[1]) / (e?.scale || 1) } }
      function apply() { before = Cfg.o.displays.each; const was = Object.keys(before).length ? before : live(); before = was; Cfg.set("displays.each", draft); secs = 15 }
      function keep() { secs = 0; before = null }
      function revert() { secs = 0; Cfg.set("displays.each", before); before = null }
      Component.onDestruction: if (secs) Cfg.set("displays.each", before)
      Timer { running: dp.secs > 0; interval: 1000; repeat: true; onTriggered: if (dp.secs === 1) dp.revert(); else dp.secs-- }

      Rectangle {
        id: map
        Layout.fillWidth: true; implicitHeight: 260
        radius: Theme.inner; color: Theme.card
        readonly property var on: Object.keys(dp.draft).filter((n) => !dp.draft[n].off)
        readonly property var box: {
          let a = 1e9, b = 1e9, c = -1e9, d = -1e9
          for (const n of on) { const e = dp.draft[n], s = dp.sizeOf(e); a = Math.min(a, e.x); b = Math.min(b, e.y); c = Math.max(c, e.x + s.w); d = Math.max(d, e.y + s.h) }
          return on.length ? { x: a, y: b, w: c - a, h: d - b } : { x: 0, y: 0, w: 1920, h: 1080 }
        }
        readonly property real k: Math.min((width - 120) / box.w, (height - 90) / box.h)
        readonly property real ox: (width - box.w * k) / 2 - box.x * k
        readonly property real oy: (height - 20 - box.h * k) / 2 - box.y * k
        Txt { visible: !dp.mons.length; anchors.centerIn: parent; text: "Your screens appear here once Hyprland is running"; color: Theme.dim }
        Repeater {
          model: map.on
          Rectangle {
            id: scr
            required property string modelData
            readonly property var e: dp.draft[modelData]
            readonly property var s: dp.sizeOf(e)
            readonly property bool here: dp.sel === modelData
            width: s.w * map.k - 4; height: s.h * map.k - 4; radius: 12
            Binding on x { when: !dg.drag.active; value: map.ox + scr.e.x * map.k + 2 }
            Binding on y { when: !dg.drag.active; value: map.oy + scr.e.y * map.k + 2 }
            z: dg.drag.active ? 2 : 0
            color: here ? Theme.accent : Theme.ctl
            Behavior on color { ColorAnimation { duration: Theme.ms(180) } }
            Column {
              anchors.centerIn: parent
              Txt { anchors.horizontalCenter: parent.horizontalCenter; text: scr.modelData; step: 2; weight: Font.Bold; color: scr.here ? Theme.ink : Theme.fg }
              Txt { anchors.horizontalCenter: parent.horizontalCenter; text: scr.e.mode.split("@")[0].replace("x", " × "); step: -2; color: scr.here ? Theme.ink : Theme.fg }
            }
            MouseArea {
              id: dg
              anchors.fill: parent; drag.target: scr; cursorShape: Qt.SizeAllCursor; preventStealing: true
              onPressed: dp.sel = scr.modelData
              onReleased: if (drag.active) scr.drop()
            }
            // Snap to the closest side of the closest other screen, so there are never gaps or overlaps.
            function drop() {
              const px = (x - 2 - map.ox) / map.k, py = (y - 2 - map.oy) / map.k, w = s.w, h = s.h
              let best = null, d0 = 1e12
              for (const n of map.on) {
                if (n === modelData) continue
                const o = dp.draft[n], z = dp.sizeOf(o)
                const cx = Math.max(o.x - w + 80, Math.min(px, o.x + z.w - 80)), cy = Math.max(o.y - h + 80, Math.min(py, o.y + z.h - 80))
                const near = (v, list) => { for (const l of list) if (Math.abs(v - l) < 90) return l; return v }
                const ax = near(cx, [o.x, o.x + z.w - w, o.x + (z.w - w) / 2]), ay = near(cy, [o.y, o.y + z.h - h, o.y + (z.h - h) / 2])
                for (const c of [[o.x - w, ay], [o.x + z.w, ay], [ax, o.y - h], [ax, o.y + z.h]]) {
                  const dist = Math.hypot(c[0] - px, c[1] - py)
                  const hit = map.on.some((q) => { if (q === modelData) return false; const e = dp.draft[q], f = dp.sizeOf(e); return c[0] < e.x + f.w - 1 && c[0] + w > e.x + 1 && c[1] < e.y + f.h - 1 && c[1] + h > e.y + 1 })
                  if (!hit && dist < d0) { d0 = dist; best = c }
                }
              }
              if (best) {
                const n = Object.assign({}, dp.draft)
                n[modelData] = Object.assign({}, n[modelData], { x: Math.round(best[0]), y: Math.round(best[1]) })
                const mx = Math.min(...map.on.map((q) => n[q].x)), my = Math.min(...map.on.map((q) => n[q].y))
                for (const q of map.on) n[q] = Object.assign({}, n[q], { x: n[q].x - mx, y: n[q].y - my })
                dp.draft = n
              } else dp.draft = Object.assign({}, dp.draft)
            }
          }
        }
        Txt { visible: map.on.length > 1; anchors { bottom: parent.bottom; bottomMargin: 12; horizontalCenter: parent.horizontalCenter } text: "Drag the screens to match your desk"; step: -2; color: Theme.dim }
      }
      RowLayout {
        visible: dp.dirty || dp.secs > 0
        spacing: 8
        Txt { Layout.fillWidth: true; text: dp.secs ? "Keep these settings? Going back in " + dp.secs : "Not applied yet"; weight: Font.Medium }
        Btn { text: dp.secs ? "Go back" : "Discard"; onClicked: dp.secs ? dp.revert() : dp.sync() }
        Btn { on: true; text: dp.secs ? "Keep" : "Apply"; onClicked: dp.secs ? dp.keep() : dp.apply() }
      }
      Head { visible: !!dp.m; text: dp.m ? dp.sel + "  ·  " + dp.m.description : "" }
      Card {
        visible: !!dp.d
        Line { title: "Resolution"; Pick {
          options: { const seen = []; for (const x of dp.m?.availableModes ?? []) { const r = x.split("@")[0]; if (!seen.includes(r)) seen.push(r) } return seen.map((r) => [r, r.replace("x", " × ")]) }
          value: dp.d?.mode.split("@")[0]
          onPicked: (v) => dp.edit("mode", v + "@" + dp.m.availableModes.filter((x) => x.startsWith(v + "@")).map((x) => parseFloat(x.split("@")[1])).sort((a, b) => b - a)[0].toFixed(2))
        } }
        Line { title: "Refresh rate"; Pick {
          options: (dp.m?.availableModes ?? []).filter((x) => x.startsWith(dp.d?.mode.split("@")[0] + "@")).map((x) => [parseFloat(x.split("@")[1]).toFixed(2), Math.round(parseFloat(x.split("@")[1])) + " Hz"])
          value: dp.d?.mode.split("@")[1]
          onPicked: (v) => dp.edit("mode", dp.d.mode.split("@")[0] + "@" + v)
        } }
        Line { title: "Scale"; Pick { options: [[1, "100%"], [1.25, "125%"], [1.5, "150%"], [1.6, "160%"], [2, "200%"]]; value: dp.d?.scale; onPicked: (v) => dp.edit("scale", v) } }
        Line { title: "Rotation"; Pick { options: [[0, "Landscape"], [1, "Portrait left"], [3, "Portrait right"], [2, "Upside down"]]; value: dp.d?.transform; onPicked: (v) => dp.edit("transform", v) } }
        Line { title: "Main display"; hint: "Shows the dock and volume level"; Toggle { on: Sys.mainScreen === dp.sel; onToggled: Cfg.set("displays.main", dp.sel) } }
        Line { visible: dp.mons.length > 1; title: "Use this screen"; Toggle { on: !(dp.d?.off ?? false); onToggled: if (dp.d.off || map.on.length > 1) dp.edit("off", !dp.d.off) } }
      }
      Flow {
        Layout.fillWidth: true; spacing: 8
        Repeater { model: Object.keys(dp.draft).filter((n) => dp.draft[n].off); Btn { required property string modelData; icon: "desktop_access_disabled"; text: modelData + " is off"; onClicked: dp.sel = modelData } }
      }
    }
  }

  Component {
    id: sound
    ColumnLayout {
      spacing: 10
      Head { text: "Output" }
      Card {
        Line { title: "Device"; Pick { options: Sys.sinks.map((n) => [n.id, Sys.nodeName(n)]); value: Sys.sink?.id; onPicked: (v) => Sys.useSink(Sys.sinks.find((n) => n.id === v)) } }
        Line { title: "Volume"; Btn { h: 36; icon: Sys.volumeIcon; on: Sys.muted; onClicked: Sys.mute() } Slide { implicitWidth: 260; to: Sys.maxVolume; value: Sys.volume; onMoved: (v) => Sys.setVolume(v) } Txt { text: Math.round(Sys.volume * 100) + "%"; step: -1; Layout.preferredWidth: 46; horizontalAlignment: Text.AlignRight } }
      }
      Head { text: "Input" }
      Card {
        Line { title: "Device"; Pick { options: Sys.sources.map((n) => [n.id, Sys.nodeName(n)]); value: Sys.mic?.id; onPicked: (v) => Sys.useSource(Sys.sources.find((n) => n.id === v)) } }
        Line { title: "Level"; Btn { h: 36; icon: Sys.mic?.audio?.muted ? "mic_off" : "mic"; on: Sys.mic?.audio?.muted ?? false; onClicked: if (Sys.mic?.audio) Sys.mic.audio.muted = !Sys.mic.audio.muted } Slide { implicitWidth: 260; value: Sys.mic?.audio?.volume ?? 0; onMoved: (v) => { if (Sys.mic?.audio) Sys.mic.audio.volume = v } } Txt { text: Math.round((Sys.mic?.audio?.volume ?? 0) * 100) + "%"; step: -1; Layout.preferredWidth: 46; horizontalAlignment: Text.AlignRight } }
      }
      Head { visible: Sys.streams.length > 0; text: "Apps" }
      Card {
        Repeater {
          model: ScriptModel { values: Sys.streams }
          Line {
            required property var modelData
            title: modelData.properties["application.name"] ?? modelData.name; hint: modelData.properties["media.name"] ?? ""
            Slide { implicitWidth: 260; value: modelData.audio?.volume ?? 0; onMoved: (v) => modelData.audio.volume = v }
          }
        }
      }
      Head { text: "Equaliser" }
      Card {
        Line { title: "Equaliser"; hint: "Uses EasyEffects"; icon: "equalizer"; Toggle { on: Cfg.o.eq.on; onToggled: Cfg.toggle("eq.on") } }
        Item {
          visible: Cfg.o.eq.on; Layout.fillWidth: true; implicitHeight: 270
          Rectangle { anchors.fill: parent; color: Theme.card; radius: 5 }
          Row { id: es; x: 16; y: 14; spacing: 6; Repeater { model: Eq.sets; Btn { required property var modelData; h: 36; on: JSON.stringify(Eq.bands) === JSON.stringify(modelData[1]); text: modelData[0]; onClicked: Cfg.set("eq.bands", modelData[1]) } } }
          Row {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 14 }
            Repeater {
              model: 10
              Column {
                id: bd
                required property int index
                width: parent.width / 10; spacing: 4
                Txt { anchors.horizontalCenter: parent.horizontalCenter; text: (Eq.bands[bd.index] > 0 ? "+" : "") + Eq.bands[bd.index]; step: -3; color: Theme.dim }
                Item { width: parent.width; height: 140; Slide { anchors.centerIn: parent; width: 140; rotation: -90; from: -12; to: 12; step: 1; value: Eq.bands[bd.index]; onMoved: (v) => Eq.band(bd.index, v) } }
                Txt { anchors.horizontalCenter: parent.horizontalCenter; text: Eq.hz[bd.index] >= 1000 ? Eq.hz[bd.index] / 1000 + "k" : Eq.hz[bd.index]; step: -3 }
              }
            }
          }
        }
      }
    }
  }

  Component {
    id: pointer
    ColumnLayout {
      id: pt
      spacing: 10
      Head { text: "Pointer theme" }
      Txt { visible: !Sys.cursors.length; text: "No pointer themes found in ~/.icons or /usr/share/icons"; color: Theme.dim }
      Flow {
        Layout.fillWidth: true; spacing: 8
        Repeater {
          model: Sys.cursors
          Rectangle {
            id: cu
            required property var modelData
            readonly property bool here: Cfg.o.pointer.theme === modelData[0]
            width: (pt.width - 24) / 4; height: 112; radius: Theme.inner
            color: Theme.card; border.width: here ? 2 : 0; border.color: Theme.accent
            Icon { anchors.horizontalCenter: parent.horizontalCenter; y: 40 - size / 2; name: "arrow_selector_tool"; on: true; size: Math.max(18, Math.min(60, Cfg.o.pointer.size * 1.2)); color: cu.here ? Theme.accent : Theme.fg }
            Txt { anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 10 } horizontalAlignment: Text.AlignHCenter; text: cu.modelData[1]; step: -2; weight: Font.Medium }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Cfg.set("pointer.theme", cu.modelData[0]) }
          }
        }
      }
    }
  }

  Component {
    id: keybinds
    ColumnLayout {
      id: kb
      spacing: 10
      function edit(i, k, v) { Cfg.set("keys", Cfg.o.keys.map((x, j) => j === i ? Object.assign({}, x, { [k]: v }) : x)) }
      RowLayout {
        Head { Layout.fillWidth: true; text: "Shortcuts" }
        Btn { h: 34; icon: "add"; text: "Add"; onClicked: Cfg.set("keys", Cfg.o.keys.concat([{ k: "", a: "custom", c: "" }])) }
      }
      Card {
        Repeater {
          model: Cfg.o.keys.length
          Rectangle {
            id: key
            required property int index
            readonly property var d: Cfg.o.keys[index] ?? ({ k: "", a: "custom" })
            readonly property bool clash: !!d.k && Cfg.o.keys.some((x, j) => j !== index && x.k.replace(/\s/g, "") === d.k.replace(/\s/g, ""))
            Layout.fillWidth: true; implicitHeight: 60; radius: 5; color: Theme.card
            RowLayout {
              anchors { fill: parent; leftMargin: 14; rightMargin: 10 }
              spacing: 10
              Field { implicitWidth: 210; text: key.d.k; hint: "SUPER + T"; onAccepted: (t) => { t = t.toUpperCase().split("+").map((x) => x.trim()).filter((x) => x).join(" + "); if (t !== key.d.k) kb.edit(key.index, "k", t) } }
              Txt { visible: key.clash; text: "Used twice"; step: -2; color: Theme.bad }
              Item { Layout.fillWidth: true; visible: key.d.a !== "custom" }
              Field { visible: key.d.a === "custom"; Layout.fillWidth: true; text: key.d.c ?? ""; hint: "Command"; onAccepted: (t) => { if (t !== (key.d.c ?? "")) kb.edit(key.index, "c", t) } }
              Pick { options: Schema.ACTIONS.map((a) => [a.a, a.n]); value: key.d.a; onPicked: (v) => kb.edit(key.index, "a", v) }
              Btn { h: 36; flat: true; icon: "delete"; onClicked: Cfg.set("keys", Cfg.o.keys.filter((x, j) => j !== key.index)) }
            }
          }
        }
      }
      Txt { Layout.fillWidth: true; step: -2; color: Theme.dim; wrapMode: Text.Wrap; text: "Always on: Super with 1 to 0 switches workspace, and adding Shift moves the window there." }
    }
  }

  Component {
    id: fonts
    Rectangle {
      implicitHeight: tc.implicitHeight + 48; radius: Theme.inner; color: Theme.card
      ColumnLayout {
        id: tc
        anchors { left: parent.left; right: parent.right; margins: 24; verticalCenter: parent.verticalCenter }
        spacing: 8
        Txt { Layout.fillWidth: true; text: "The quick brown fox"; font.pixelSize: Theme.size * 2.4; weight: Font.Bold }
        Txt { Layout.fillWidth: true; text: "Documents look like this, 0123456789"; font.family: Cfg.o.fonts.doc; color: Theme.dim }
        Txt { Layout.fillWidth: true; text: "const mono = { il: 1, O0: 0 } // -> != =>"; font.family: Cfg.o.fonts.mono; color: Theme.dim }
      }
    }
  }

  Component {
    id: themes
    GridLayout {
      columns: 3; columnSpacing: 8; rowSpacing: 8; uniformCellWidths: true
      Repeater {
        model: [["wallpaper", "From wallpaper"], ["accent", "Accent"]].concat(Object.keys(Schema.THEMES).map((k) => [k, Schema.THEMES[k][0]]))
        Rectangle {
          id: th
          required property var modelData
          readonly property bool here: Cfg.o.theme.source === modelData[0]
          readonly property var p: Schema.THEMES[modelData[0]]?.slice(2) ?? (here ? Theme.p : Theme.generate(modelData[0] === "accent" ? Theme.toLch(Qt.color(Cfg.o.theme.accent)) : { l: 0.7, c: 0.06, h: -1.7 }, Cfg.o.theme.mode !== "light", Cfg.o.theme.tone))
          Layout.fillWidth: true; implicitHeight: 92; radius: Theme.inner
          color: p[0]; border.width: here ? 3 : 0; border.color: Theme.accent
          Txt { x: 18; y: 14; text: th.modelData[1]; weight: Font.Bold; color: th.p[4] }
          Icon { visible: th.here; name: "check_circle"; on: true; color: Theme.accent; anchors { right: parent.right; top: parent.top; margins: 14 } }
          Row { x: 18; y: 52; spacing: 6; Repeater { model: [6, 2, 5, 7, 8]; Rectangle { required property int modelData; width: modelData === 6 ? 44 : 22; height: 22; radius: 11; color: th.p[modelData] } } }
          MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Cfg.set("theme.source", th.modelData[0]) }
        }
      }
    }
  }

  Component {
    id: desktop
    ColumnLayout {
      spacing: 10
      Card { Line { title: "Arrange"; hint: "Or right click the wallpaper"; icon: "drag_pan"; Btn { on: Desk.edit; icon: Desk.edit ? "check" : "edit"; text: Desk.edit ? "Done" : "Arrange widgets"; onClicked: Desk.edit = !Desk.edit } } }
      Head { text: "Add a widget" }
      Flow { Layout.fillWidth: true; spacing: 8; Repeater { model: Desk.kinds; Btn { required property var modelData; h: 44; icon: modelData[2]; text: modelData[1]; onClicked: { Desk.add(modelData[0]); Desk.edit = true } } } }
    }
  }

  Component {
    id: looks
    ColumnLayout {
      id: lk
      spacing: 10
      property string sure: ""
      Component.onCompleted: Presets.scan()
      Card { Line { title: "Save the look you have now"; hint: "Shape, colours, fonts, widgets and windows. Nothing personal goes in"; icon: "add"; Field { id: nm; hint: "Name"; implicitWidth: 180; input.Keys.onReturnPressed: sv.clicked() } Btn { id: sv; h: 40; on: true; text: "Save"; enabled: Presets.clean(nm.text) !== ""; onClicked: { Presets.save(nm.text); nm.text = "" } } } }
      Head { visible: Presets.names.length > 0; text: "Yours" }
      Card {
        visible: Presets.names.length > 0
        Repeater {
          model: Presets.names
          Line {
            required property string modelData
            title: modelData; icon: "style"
            Btn { h: 36; flat: true; danger: lk.sure === modelData; text: lk.sure === modelData ? "Really delete" : "Delete"; onClicked: { if (lk.sure === modelData) Presets.drop(modelData); else lk.sure = modelData } }
            Btn { h: 36; text: "Use"; onClicked: Presets.use(modelData) }
          }
        }
      }
      Btn { icon: "folder_open"; text: "Open the folder to share or add looks"; onClicked: Sys.sh("xdg-open " + Sys.q(Presets.dir)) }
    }
  }

  Component {
    id: wallpaper
    ColumnLayout {
      id: wp
      spacing: 10
      Component.onCompleted: Walls.scan()
      Txt { visible: !Walls.files.length; text: "No pictures in " + Cfg.o.wall.dir + " yet"; color: Theme.dim }
      GridView {
        id: gv
        Layout.fillWidth: true; Layout.preferredHeight: Math.min(3, Math.ceil(count / 3)) * cellHeight
        visible: count > 0
        cellWidth: Math.floor(width / 3); cellHeight: Math.round(cellWidth * 0.6)
        clip: true; model: Walls.files; boundsBehavior: Flickable.StopAtBounds
        delegate: Item {
          id: im
          required property string modelData
          readonly property bool here: Cfg.o.wall.path === modelData
          width: gv.cellWidth; height: gv.cellHeight
          ClippingRectangle {
            anchors { fill: parent; margins: 4 }
            radius: Theme.inner; color: Theme.ctl; border.width: im.here ? 3 : 0; border.color: Theme.accent
            Column { visible: Walls.isVideo(im.modelData); anchors.centerIn: parent; spacing: 6; Icon { anchors.horizontalCenter: parent.horizontalCenter; name: "movie"; on: true; size: 34; color: Theme.accent } Txt { width: im.width - 40; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideMiddle; text: im.modelData.split("/").pop(); step: -2 } }
            Image { anchors.fill: parent; source: Walls.isVideo(im.modelData) ? "" : "file://" + im.modelData; asynchronous: true; fillMode: Image.PreserveAspectCrop; sourceSize.width: 480; scale: im.here || wm.containsMouse ? 1.06 : 1; Behavior on scale { NumberAnimation { duration: Theme.ms(300); easing.type: Easing.OutCubic } } }
          }
          MouseArea { id: wm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Cfg.set("wall.path", im.modelData) }
        }
      }
    }
  }

  Component {
    id: login
    Card {
      Line {
        title: "SDDM"; hint: Sys.login ? "Follows your colours and wallpaper" : "Not set up yet. Run install.sh from the repo"
        Btn { h: 36; visible: Sys.login; text: "Preview"; onClicked: Sys.sh("sddm-greeter-qt6 --test-mode --theme /usr/share/sddm/themes/akari") }
      }
    }
  }

  Component {
    id: bar
    ColumnLayout {
      id: br
      z: 1
      spacing: 10
      Card { Line {
        title: "Ready-made layout"; hint: "Changes the shape and widgets in one go"
        Seg { options: Object.keys(Schema.PRESETS).map((k) => [k, Schema.PRESETS[k][0]]).concat(Object.keys(Cfg.o.saved).length ? [["before", "Before"]] : []); value: Cfg.o.look.preset; onPicked: (v) => { if (v !== Cfg.o.look.preset || v === "before") Cfg.preset(v) } }
      } }
      // Miniatures of each shape on the chosen edge.
      GridLayout {
        Layout.fillWidth: true
        columns: 4; columnSpacing: 8; rowSpacing: 8; uniformCellWidths: true
        Repeater {
          model: Schema.BAR_STYLES
          Rectangle {
            id: sh
            required property var modelData
            readonly property bool here: Cfg.o.bar.style === modelData[0]
            readonly property string e: Cfg.o.bar.edge
            readonly property bool v: e === "left" || e === "right"
            Layout.fillWidth: true; implicitHeight: 142; radius: Theme.inner; color: Theme.card
            border.width: here ? 3 : 0; border.color: Theme.accent
            Rectangle {
              id: mini
              x: 16; y: 16; width: parent.width - 32; height: 78; radius: 8; color: Theme.ctl; clip: true
              Repeater {
                model: sh.modelData[0] === "hug" || sh.modelData[0] === "frame" ? 2 : 0
                Corner { required property int index; size: 12; color: sh.here ? Theme.accent : Theme.dim; turn: ({ top: [0, 1], bottom: [3, 2], left: [0, 3], right: [1, 2] })[sh.e][index]
                  x: sh.v ? (sh.e === "left" ? 11 : mini.width - 23) : index ? mini.width - 12 : 0; y: sh.v ? (index ? mini.height - 12 : 0) : sh.e === "top" ? 11 : mini.height - 23 }
              }
              Rectangle { visible: sh.modelData[0] === "frame"; anchors.fill: parent; radius: 8; color: "transparent"; border.width: 5; border.color: sh.here ? Theme.accent : Theme.dim }
              Repeater {
                model: ({ live: [[0.04, 0.2], [0.36, 0.28], [0.76, 0.2]], frame: [[0, 1]], hug: [[0, 1]], full: [[0, 1]], floating: [[0.04, 0.92]], split: [[0.04, 0.22], [0.4, 0.2], [0.74, 0.22]], island: [[0.27, 0.46]] })[sh.modelData[0]]
                Rectangle {
                  required property var modelData
                  readonly property int t: 11
                  readonly property int g: ["full", "hug", "frame"].includes(sh.modelData[0]) ? 0 : 4
                  color: sh.here ? Theme.accent : Theme.dim; radius: g ? t / 2 : 0
                  width: sh.v ? t : mini.width * modelData[1]; height: sh.v ? mini.height * modelData[1] : t
                  x: sh.v ? (sh.e === "left" ? g : mini.width - t - g) : mini.width * modelData[0]
                  y: sh.v ? mini.height * modelData[0] : sh.e === "top" ? g : mini.height - t - g
                }
              }
            }
            Txt { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 14 } text: sh.modelData[1]; step: -1; weight: Font.Bold }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Cfg.set("bar.style", sh.modelData[0]) }
          }
        }
      }
      Card { Line { title: "Edge"; Seg { options: Schema.EDGES; value: Cfg.o.bar.edge; onPicked: (v) => Cfg.set("bar.edge", v) } } }

      // Three lanes. Drag widgets between them, or out of them to remove.
      RowLayout {
        Head { Layout.fillWidth: true; text: "Widgets" }
        Txt { Layout.alignment: Qt.AlignBottom; text: "Drag to move, drop outside to remove"; step: -2; color: Theme.dim }
      }
      Item {
        id: board
        z: 5
        Layout.fillWidth: true; implicitHeight: lanes.implicitHeight
        property string held: ""
        property string over: ""
        property int slot: 0
        function put(name, lane, at) {
          const next = {}
          for (const l of ["start", "center", "end"]) next[l] = Cfg.o.bar[l].filter((n) => n !== name)
          if (lane) next[lane].splice(at, 0, name)
          for (const l in next) if (JSON.stringify(next[l]) !== JSON.stringify(Cfg.o.bar[l])) Cfg.set("bar." + l, next[l])
        }
        function aim(px, py) {
          over = ""
          for (let i = 0; i < rep.count; i++) {
            const it = rep.itemAt(i), p = it.mapFromItem(board, px, py)
            if (it.contains(p)) { over = it.key; slot = Math.max(0, Math.round((p.y - 40) / 44)) }
          }
        }
        RowLayout {
          id: lanes
          anchors { left: parent.left; right: parent.right }
          spacing: 8; uniformCellSizes: true
          Repeater {
            id: rep
            model: [["start", "Start"], ["center", "Middle"], ["end", "End"]]
            Rectangle {
              id: lane
              required property var modelData
              readonly property string key: modelData[0]
              Layout.fillWidth: true; Layout.fillHeight: true
              implicitHeight: 62 + Math.max(...["start", "center", "end"].map((l) => Cfg.o.bar[l].length)) * 44 + 20
              radius: Theme.inner; color: board.over === key ? Theme.secondC : Theme.card
              Behavior on color { ColorAnimation { duration: Theme.ms(140) } }
              Txt { x: 16; y: 12; text: lane.modelData[1]; step: -2; weight: Font.Bold; color: Theme.dim }
              Column {
                x: 10; y: 38; width: parent.width - 20; spacing: 4
                Repeater { model: Cfg.o.bar[lane.key]; Chip { required property string modelData; name: modelData; width: parent.width } }
              }
            }
          }
        }
      }
      component Chip: Item {
        id: chip
        property string name
        readonly property var info: Schema.MODULES.find((m) => m[0] === name) ?? [name, name, "extension"]
        implicitHeight: 40; implicitWidth: face.implicitWidth
        z: cm.moved ? 9 : 0
        Rectangle {
          id: face
          implicitWidth: chipRow.implicitWidth + 28
          width: chip.width; height: 40; radius: 20
          color: cm.moved ? Theme.primaryC : Theme.secondC; opacity: 1; scale: cm.moved ? 1.05 : 1
          border.width: board.over ? 1 : 0; border.color: Theme.line
          parent: cm.moved ? board : chip
          Behavior on scale { Move { base: 200 } }
          Row { id: chipRow; x: 14; anchors.verticalCenter: parent.verticalCenter; spacing: 10; Icon { name: chip.info[2]; size: 20 } Txt { anchors.verticalCenter: parent.verticalCenter; text: chip.info[1]; step: -1; weight: Font.Medium } }
          MouseArea {
            id: cm
            anchors.fill: parent; hoverEnabled: true; preventStealing: true; cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
            property point grab
            property bool moved: false
            onPressed: (e) => { grab = Qt.point(e.x, e.y); moved = false }
            onPositionChanged: (e) => {
              if (!pressed) return
              const p = mapToItem(board, e.x, e.y)
              if (!moved && Math.hypot(e.x - grab.x, e.y - grab.y) > 6) moved = true
              if (moved) { face.x = p.x - grab.x; face.y = p.y - grab.y; board.aim(p.x, p.y) }
            }
            onReleased: { const lane = board.over, at = board.slot, was = moved, n = chip.name; board.over = ""; moved = false; face.x = 0; face.y = 0; if (was) board.put(n, lane, at) }
          }
        }
      }
      Flow {
        Layout.fillWidth: true; spacing: 8
        readonly property var free: Schema.MODULES.filter((m) => !["start", "center", "end"].some((l) => Cfg.o.bar[l].includes(m[0])))
        Repeater { model: parent.free; Btn { required property var modelData; h: 40; icon: "add"; text: modelData[1]; onClicked: board.put(modelData[0], "end", 99) } }
      }
    }
  }

  Component {
    id: dock
    ColumnLayout {
      spacing: 10
      Head { text: "Pinned apps" }
      Card {
        Repeater {
          model: Cfg.o.dock.pinned
          Line {
            required property string modelData
            required property int index
            readonly property var e: DesktopEntries.byId(modelData)
            title: e?.name ?? modelData; hint: e ? "" : "Not installed"
            Btn { h: 34; flat: true; icon: "arrow_upward"; enabled: index > 0; onClicked: { const p = Cfg.o.dock.pinned.slice(); p.splice(index - 1, 0, p.splice(index, 1)[0]); Cfg.set("dock.pinned", p) } }
            Btn { h: 34; flat: true; icon: "close"; onClicked: Cfg.set("dock.pinned", Cfg.o.dock.pinned.filter((x) => x !== modelData)) }
          }
        }
        Line { title: "Pin an app"; Pick { options: DesktopEntries.applications.values.filter((a) => !a.noDisplay && !Cfg.o.dock.pinned.includes(a.id)).map((a) => [a.id, a.name]).sort((a, b) => a[1].localeCompare(b[1])); onPicked: (v) => Cfg.set("dock.pinned", Cfg.o.dock.pinned.concat([v])) } }
      }
    }
  }

  Component {
    id: power
    Card {
      Line {
        title: "Power mode"; hint: "Needs power-profiles-daemon"
        Seg {
          options: [[PowerProfile.PowerSaver, "Saver"], [PowerProfile.Balanced, "Balanced"], [PowerProfile.Performance, "Performance"]].filter((x) => x[0] !== PowerProfile.Performance || PowerProfiles.hasPerformanceProfile)
          value: PowerProfiles.profile
          onPicked: (v) => PowerProfiles.profile = v
        }
      }
    }
  }

  Component {
    id: about
    ColumnLayout {
      id: ab
      spacing: 10
      property var facts: []
      property string note: ""
      Process {
        running: true
        command: ["sh", "-c", `. /etc/os-release; echo "Name|$(cat /etc/hostname 2>/dev/null || uname -n)"; echo "System|$PRETTY_NAME"; echo "Kernel|$(uname -r)"; echo "Processor|$(sed -n 's/^model name.*: //p' /proc/cpuinfo | head -1)"; for g in "$(lspci 2>/dev/null | sed -n 's/.*\\(VGA\\|3D\\).*: //p')"; do echo "Graphics|$g"; done; echo "Memory|$(awk '/MemTotal/{printf "%.0f GB", $2/1048576}' /proc/meminfo)"; echo "Storage|$(df -h / | awk 'NR==2{print $4 " free of " $2}')"; echo "Hyprland|$(hyprctl version 2>/dev/null | head -1 | cut -c1-60)"; echo "Up for|$(uptime -p | sed 's/^up //')"`]
        stdout: StdioCollector { onStreamFinished: ab.facts = text.trim().split("\n").map((l) => l.split("|")).filter((f) => f[1]) }
      }
      Card { Repeater { model: ab.facts; Line { required property var modelData; title: modelData[0]; Txt { text: modelData[1]; color: Theme.dim; Layout.maximumWidth: 480; elide: Text.ElideRight } } } }
      Head { text: "Your settings" }
      Card {
        Line { title: "Back up"; hint: ab.note || "Saves a copy next to settings.json"; Btn { h: 36; text: "Back up"; onClicked: { Sys.sh("cp " + Sys.q(Cfg.dir + "/settings.json") + " " + Sys.q(Cfg.dir + "/settings-") + "$(date +%F-%H%M%S).json"); ab.note = "Saved in ~/.config/akari" } } }
        Line { title: "Edit by hand"; hint: "Changes show up when you save"; Btn { h: 36; text: "Open file"; onClicked: Sys.sh("xdg-open " + Sys.q(Cfg.dir + "/settings.json")) } }
        Line {
          id: rs
          property bool sure: false
          title: "Reset everything"; hint: sure ? "This can't be undone" : "Puts every setting back to how it came"
          Btn { visible: rs.sure; h: 36; text: "Cancel"; onClicked: rs.sure = false }
          Btn { h: 36; danger: true; text: rs.sure ? "Yes, reset" : "Reset"; onClicked: { if (rs.sure) Cfg.reset(); rs.sure = !rs.sure } }
        }
      }
    }
  }
}
