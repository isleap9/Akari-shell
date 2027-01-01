import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Hyprland
import Quickshell.Networking
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Wayland
import Quickshell.Widgets
import qs.ai
import qs.core
import qs.services
import qs.ui

// The small panels of the frame bar: what its icons show when you point at them, the levels, and the corner drawers.
Item {
  id: root
  required property var bar
  required property string kind
  readonly property var kinds: ({ inuse, talk, downloads, net, blue, sound, locks, battery, usage, updates, layout, window, levels, notices, tools })
  // Beside the frame's thin edges the content sits closer to the edge.
  readonly property bool rimmed: (kind === "levels" || kind === "notices" || kind === "tools")
  readonly property int lead: rimmed && kind === "notices" && Cfg.o.notif.pos.startsWith("top") ? 6 : 16
  readonly property bool onLeft: rimmed && (kind === "notices" ? Cfg.o.notif.pos.endsWith("left") !== bar.flipped : bar.flipped)
  implicitWidth: ld.implicitWidth + (rimmed ? 22 : 32); implicitHeight: ld.implicitHeight + (rimmed && kind !== "levels" ? 22 : 32)
  Loader { id: ld; x: root.onLeft ? 6 : 16; y: root.lead; sourceComponent: root.kinds[root.kind] ?? null }
  function page(id) { bar.close(); Sys.sh("qs -c akari ipc call shell page " + id) }

  component Head: Say { Layout.fillWidth: true; pt: 14; weight: Font.Medium }
  component Sub: Say { Layout.fillWidth: true; color: Theme.dim }
  component More: Pad { property string to; Layout.fillWidth: true; Layout.topMargin: 12; pad: 4; size: 22; tone: "tonal"; toggle: true; fill: Theme.primaryC; ink: Theme.primaryInk; icon: "settings"; text: "Open settings"; onClicked: root.page(to) }

  // Who uses the microphone or the camera.
  Component {
    id: inuse
    ColumnLayout {
      spacing: 8; width: 320
      Head { text: InUse.mic && InUse.cam ? "Microphone and camera in use" : InUse.mic ? "Microphone in use" : InUse.cam ? "Camera in use" : "Nothing in use" }
      Sub { visible: !InUse.apps.length; wrapMode: Text.Wrap; text: "No app uses the microphone or the camera" }
      Repeater {
        model: ScriptModel { values: InUse.apps; objectProp: "name" }
        RowLayout {
          id: user
          required property var modelData
          readonly property var now: InUse.apps.find((a) => a.name === modelData.name) ?? modelData
          spacing: 10
          AppIcon { size: 26; icon: Sys.iconFor(user.modelData.name) }
          Say { Layout.fillWidth: true; text: user.modelData.name; pt: 14 }
          Icon { visible: user.now.mic; name: "mic"; size: 20; on: true; color: Theme.warn }
          Icon { visible: user.now.cam; name: "videocam"; size: 20; on: true; color: Theme.warn }
        }
      }
      FrameSwitch { visible: !!Sys.mic?.audio; Layout.topMargin: 8; label: "Microphone on"; on: !(Sys.mic?.audio?.muted ?? true); onToggled: Sys.mic.audio.muted = !Sys.mic.audio.muted }
      More { to: "sound" }
    }
  }
  // Dictation: that it listens, and what you said last.
  Component {
    id: talk
    ColumnLayout {
      id: tk
      readonly property bool listens: Dictate.phase === "listen"
      spacing: 8; width: 320
      Component.onCompleted: Dictate.shown++
      Component.onDestruction: Dictate.shown--
      Connections { target: Dictate; function onAway() { root.bar.close() } }
      Head { text: tk.listens ? "Listening" : Dictate.busy ? "Writing it down" : "Dictation" }
      Sub { visible: text; wrapMode: Text.Wrap; text: tk.listens && Sys.mic?.audio?.muted ? "Your microphone is muted" : tk.listens ? "It stays on this PC" : !Dictate.busy ? Dictate.note : "" }
      // How loud you are, so you can see that it hears you.
      Rectangle {
        visible: tk.listens; Layout.fillWidth: true; Layout.topMargin: 4; Layout.bottomMargin: 4; implicitHeight: 8; radius: 4; color: Theme.secondC
        PwNodePeakMonitor { id: peak; node: Sys.mic; enabled: tk.listens }
        Rectangle { height: parent.height; radius: 4; color: Theme.accent; width: Math.max(height, parent.width * Math.min(1, Math.sqrt(Math.max(0, ...(peak.peaks ?? []))))); Behavior on width { NumberAnimation { duration: Theme.ms(90) } } }
      }
      RowLayout {
        visible: !!Dictate.last && !Dictate.busy; spacing: 8
        Say { Layout.fillWidth: true; text: Dictate.last; wrapMode: Text.Wrap; maximumLineCount: 6; elide: Text.ElideRight }
        Pad { tone: "text"; size: 20; pad: 4; icon: "content_copy"; Accessible.name: "Copy what you said"; onClicked: { Quickshell.clipboardText = Dictate.last; root.bar.close() } }
      }
      RowLayout {
        Layout.fillWidth: true; Layout.topMargin: 4; spacing: 8
        visible: tk.listens || !Dictate.busy
        Pad { Layout.fillWidth: true; icon: tk.listens ? "check" : "mic"; size: 22; text: tk.listens ? "Type it" : "Talk"; onClicked: { if (!tk.listens) root.bar.close(); Dictate.toggle(false) } }
        Pad { visible: tk.listens; Layout.fillWidth: true; tone: "tonal"; icon: "close"; size: 22; text: "Cancel"; onClicked: { Dictate.cancel(); root.bar.close() } }
      }
      More { to: "dictation" }
    }
  }
  // What is being downloaded, and what has just arrived.
  Component {
    id: downloads
    ColumnLayout {
      spacing: 8; width: 340
      Component.onCompleted: Downloads.held = true
      Component.onDestruction: Downloads.held = false
      Head { text: Downloads.busy ? Downloads.list.length + (Downloads.list.length === 1 ? " download" : " downloads") : Downloads.done.length ? "Downloaded" : "No downloads" }
      Repeater {
        model: ScriptModel { values: Downloads.list; objectProp: "file" }
        ColumnLayout {
          id: dl
          required property var modelData
          readonly property var now: Downloads.list.find((d) => d.file === modelData.file) ?? modelData
          spacing: 0
          Say { Layout.fillWidth: true; text: dl.now.name; elide: Text.ElideMiddle }
          Sub { pt: 11; text: Downloads.size(dl.now.size) + (dl.now.rate ? "  ·  " + Downloads.speed(dl.now.rate) : "") }
        }
      }
      Repeater {
        model: ScriptModel { values: Downloads.done; objectProp: "path" }
        RowLayout {
          id: fin
          required property var modelData
          spacing: 8
          Icon { name: "check_circle"; size: 20; on: true; color: Theme.accent }
          Say { Layout.fillWidth: true; text: fin.modelData.name; elide: Text.ElideMiddle }
          Pad { tone: "text"; size: 20; pad: 4; icon: "open_in_new"; Accessible.name: "Open " + fin.modelData.name; onClicked: { root.bar.close(); Sys.sh("xdg-open " + Sys.q(fin.modelData.path)) } }
        }
      }
      More { icon: "folder_open"; text: "Open the folder"; onClicked: { root.bar.close(); Sys.sh("xdg-open " + Sys.q(Downloads.dir)) } }
    }
  }
  Component {
    id: net
    ColumnLayout {
      id: nt
      readonly property var found: Net.wifi && Networking.wifiEnabled ? Net.wifi.networks.values.filter((n) => n.name) : []
      spacing: 8; width: 320
      Head { text: Net.wifi ? "Wireless" : "Ethernet" }
      FrameSwitch { visible: !!Net.wifi; label: "Enabled"; on: Networking.wifiEnabled; onToggled: Networking.wifiEnabled = !Networking.wifiEnabled }
      Sub { Layout.topMargin: 8; text: !Net.wifi ? Net.label : nt.found.length + (nt.found.length === 1 ? " network available" : " networks available") }
      Repeater {
        model: ScriptModel { values: nt.found.slice().sort((a, b) => (b.connected - a.connected) || (b.known - a.known) || (b.signalStrength - a.signalStrength)).slice(0, 8) }
        FrameLink {
          required property var modelData
          icon: Net.bars(modelData.signalStrength); label: modelData.name; on: modelData.connected; busy: modelData.stateChanging; lock: !modelData.known
          // New secured networks need a password, which the settings page asks for.
          onPicked: modelData.connected ? modelData.disconnect() : modelData.known ? modelData.connect() : root.page("network")
        }
      }
      More { to: "network" }
    }
  }
  Component {
    id: blue
    ColumnLayout {
      id: bl
      readonly property var a: Bluetooth.defaultAdapter
      readonly property var all: a?.enabled ? Bluetooth.devices.values.filter((d) => d.name) : []
      readonly property int linked: all.filter((d) => d.connected).length
      spacing: 8; width: 320
      Head { text: "Bluetooth" }
      FrameSwitch { visible: !!bl.a; label: "Enabled"; on: bl.a?.enabled ?? false; onToggled: bl.a.enabled = !bl.a.enabled }
      FrameSwitch { visible: bl.a?.enabled ?? false; label: "Discovering"; on: bl.a?.discovering ?? false; onToggled: bl.a.discovering = !bl.a.discovering }
      Sub { Layout.topMargin: 8; text: !bl.a ? "No adapter found" : bl.all.length + (bl.all.length === 1 ? " device available" : " devices available") + (bl.linked ? " (" + bl.linked + " connected)" : "") }
      Repeater {
        model: ScriptModel { values: bl.all.slice().sort((x, y) => (y.connected - x.connected) || (y.paired - x.paired)).slice(0, 5) }
        FrameLink {
          required property var modelData
          icon: modelData.connected ? "bluetooth_connected" : "bluetooth"; label: modelData.name; tail: modelData.batteryAvailable ? Math.round(modelData.battery * 100) + "%" : ""; on: modelData.connected
          onPicked: modelData.connected ? modelData.disconnect() : modelData.paired ? modelData.connect() : root.page("bluetooth")
        }
      }
      More { to: "bluetooth" }
    }
  }
  Component {
    id: sound
    ColumnLayout {
      spacing: 12; width: 320
      Head { text: "Output device" }
      Repeater {
        model: ScriptModel { values: Together.on ? Together.choices : Sys.sinks }
        ColumnLayout {
          id: out
          required property var modelData
          readonly property bool on: Together.on ? Together.has(modelData) : modelData === Sys.sink
          spacing: 10
          FrameRadio { many: Together.on; label: Sys.nodeName(out.modelData); on: out.on; onPicked: Together.on ? Together.tick(out.modelData) : Sys.useSink(out.modelData) }
          FrameLoud { visible: Together.active && out.on; Layout.leftMargin: 24; node: out.modelData; label: Sys.nodeName(out.modelData) }
        }
      }
      Repeater { model: Together.on ? Together.away : []; FrameRadio { required property var modelData; many: true; on: true; opacity: 0.6; label: modelData.l + ", not connected"; onPicked: Together.drop(modelData.n) } }
      FrameSwitch { visible: Together.choices.length > 1 || Together.on; Layout.topMargin: 4; label: "Several at once"; on: Together.on; onToggled: Together.toggle() }
      Sub { visible: Together.on && Together.outs.length < 2; text: "Tick another output to play through both"; wrapMode: Text.Wrap }
      Head { Layout.topMargin: 12; text: (Together.active ? "All together" : "Volume") + (Sys.muted ? " (muted)" : " (" + Math.round(Sys.volume * 100) + "%)") }
      FrameLoud { visible: Together.active; h: 36; node: Sys.sink; label: "All together" }
      Swell { visible: !Together.active; Layout.fillWidth: true; h: 36; label: "Volume"; value: Sys.volume / Sys.maxVolume; onMoved: (v) => Sys.setVolume(v * Sys.maxVolume) }
      Head { visible: !!Sys.mic?.audio; Layout.topMargin: 12; text: Sys.mic?.audio?.muted ? "Microphone (muted)" : "Microphone (" + Math.round((Sys.mic?.audio?.volume ?? 0) * 100) + "%)" }
      Swell { visible: !!Sys.mic?.audio; Layout.fillWidth: true; h: 36; label: "Microphone"; value: Sys.mic?.audio?.volume ?? 0; onMoved: (v) => Sys.mic.audio.volume = v }
      More { to: "sound" }
    }
  }
  Component {
    id: locks
    Say { text: "Caps lock " + (Locks.caps ? "enabled" : "disabled") }
  }
  // How much of the plans of Claude Code and OpenCode is used.
  Component {
    id: usage
    ColumnLayout {
      spacing: 8; width: 300
      Component.onCompleted: AiUsage.fresh(60)
      Repeater {
        model: AiUsage.list
        ColumnLayout {
          id: plan
          required property var modelData
          required property int index
          spacing: 8
          RowLayout {
            Layout.topMargin: plan.index ? 12 : 0; spacing: 8
            Icon { name: plan.modelData.icon; size: 20; on: true; color: Theme.accent }
            Head { text: plan.modelData.name }
          }
          Repeater {
            model: plan.modelData.limits
            ColumnLayout {
              id: lim
              required property var modelData
              spacing: 4
              RowLayout {
                Say { text: lim.modelData.name }
                Say { Layout.fillWidth: true; pt: 11; color: Theme.line; text: AiUsage.until(lim.modelData.at) }
                Say { text: Math.round(lim.modelData.used) + "%"; weight: Font.Medium; color: lim.modelData.used >= 75 ? AiUsage.ink(lim.modelData.used) : Theme.fg }
              }
              Rectangle {
                Layout.fillWidth: true; implicitHeight: 8; radius: 4; color: Theme.secondC
                Rectangle { width: Math.max(8, parent.width * Math.min(1, lim.modelData.used / 100)); height: 8; radius: 4; color: AiUsage.ink(lim.modelData.used) }
              }
            }
          }
        }
      }
      Sub { visible: !AiUsage.list.length; wrapMode: Text.Wrap; text: AiUsage.busy ? "Looking…" : "Neither Claude Code nor OpenCode reports a plan with limits" }
      More { icon: "auto_awesome"; text: "Open the chat"; onClicked: root.bar.toggle("ai", null) }
    }
  }
  // The waiting updates: what they are, and the buttons to install them or look again.
  Component {
    id: updates
    ColumnLayout {
      id: ud
      readonly property bool on: Cfg.o.updates.on
      readonly property string when: !Updates.last ? "" : Qt.formatDate(Updates.last, "yyyyMMdd") === Qt.formatDate(new Date(), "yyyyMMdd") ? Updates.last.toLocaleTimeString(Qt.locale(), Locale.ShortFormat) : Updates.last.toLocaleString(Qt.locale(), "ddd ") + Updates.last.toLocaleTimeString(Qt.locale(), Locale.ShortFormat)
      spacing: 8; width: 340
      Head { text: !ud.on ? "Not looking for updates" : Updates.count ? Updates.count + (Updates.count === 1 ? " update" : " updates") + " waiting" : Updates.last ? "Up to date" : "Updates" }
      Sub { visible: ud.on; text: Updates.busy ? "Looking…" : (Updates.failed ? "Couldn't look for updates. " : "") + (ud.when ? "Last checked " + ud.when : Updates.failed ? "" : "Not checked yet") }
      ListView {
        id: ul
        visible: count > 0; Layout.fillWidth: true; Layout.topMargin: 4
        implicitHeight: Math.min(contentHeight, 290); clip: true; spacing: 6; boundsBehavior: Flickable.StopAtBounds
        model: Updates.list
        delegate: RowLayout {
          id: pkg
          required property string modelData
          readonly property var w: modelData.trim().split(/\s+/)      // name, old, "->", new
          width: ul.width; spacing: 8
          Say { Layout.fillWidth: true; text: pkg.w[0]; elide: Text.ElideRight }
          Say { visible: Updates.aur.includes(pkg.w[0]); pt: 10; text: "AUR"; color: Theme.accent }
          Say { Layout.maximumWidth: 130; pt: 11; text: pkg.w[3] ?? ""; color: Theme.dim; elide: Text.ElideRight }
        }
      }
      RowLayout {
        Layout.topMargin: 12; spacing: 8
        Pad { Layout.fillWidth: true; enabled: Updates.count > 0; icon: "download"; size: 22; text: "Install"; onClicked: { root.bar.close(); Updates.install() } }
        Pad { enabled: ud.on && !Updates.busy; tone: "tonal"; icon: "refresh"; size: 22; Accessible.name: "Check now"; onClicked: Updates.check() }
        Pad { tone: "tonal"; icon: "settings"; size: 22; Accessible.name: "Open settings"; onClicked: root.page("updates") }
      }
    }
  }
  Component {
    id: battery
    ColumnLayout {
      id: bt
      readonly property var d: UPower.displayDevice
      readonly property int mins: Math.round((UPower.onBattery ? d?.timeToEmpty : d?.timeToFull) / 60) || 0
      readonly property var kinds: [[PowerProfile.PowerSaver, "energy_savings_leaf"], [PowerProfile.Balanced, "balance"], [PowerProfile.Performance, "rocket_launch"]]
      spacing: 12; width: 250
      Say { text: bt.d?.isLaptopBattery ? "Remaining: " + Math.round(bt.d.percentage * 100) + "%" : "No battery detected" }
      Say { Layout.fillWidth: true; wrapMode: Text.Wrap; text: !bt.d?.isLaptopBattery ? "Power profile: " + (PowerProfiles.profile === PowerProfile.PowerSaver ? "Power saver" : PowerProfiles.profile === PowerProfile.Performance ? "Performance" : "Balanced") : bt.mins ? (UPower.onBattery ? "Time remaining: " : "Time until charged: ") + Math.floor(bt.mins / 60) + "h " + bt.mins % 60 + "m" : UPower.onBattery ? "On battery" : "Plugged in" }
      Rectangle {
        Layout.alignment: Qt.AlignHCenter; implicitWidth: 160; implicitHeight: 40; radius: 20; color: Theme.card
        Rectangle { x: 4 + 60 * Math.max(0, bt.kinds.findIndex((k) => k[0] === PowerProfiles.profile)); y: 4; width: 32; height: 32; radius: 16; color: Theme.accent; Behavior on x { Move { base: 440 } } }
        Repeater {
          model: bt.kinds
          Icon {
            required property var modelData
            required property int index
            x: 10 + 60 * index; y: 10; size: 20; name: modelData[1]; color: modelData[0] === PowerProfiles.profile ? Theme.ink : Theme.fg
            opacity: index < 2 || PowerProfiles.hasPerformanceProfile ? 1 : 0.38
            MouseArea { anchors { fill: parent; margins: -8 } cursorShape: Qt.PointingHandCursor; enabled: parent.opacity === 1; onClicked: PowerProfiles.profile = parent.modelData[0] }
          }
        }
      }
    }
  }
  Component {
    id: layout
    ColumnLayout {
      spacing: 12; width: 320
      Head { text: "Keyboard layouts" }
      Repeater { model: Sys.layouts; FrameRadio { required property string modelData; required property int index; label: Sys.options("layouts").find((l) => l[0] === modelData)?.[1] ?? modelData.toUpperCase(); on: index === Sys.layoutNow; onPicked: Sys.sh("hyprctl switchxkblayout all " + index) } }
      More { to: "keyboard" }
    }
  }
  // The active window, live.
  Component {
    id: window
    ColumnLayout {
      id: wn
      readonly property var act: ToplevelManager.activeToplevel
      spacing: 12; width: 400
      RowLayout {
        spacing: 12
        AppIcon { size: 44; icon: Sys.iconFor(wn.act?.appId ?? "") }
        ColumnLayout { spacing: 0; Say { Layout.fillWidth: true; text: wn.act?.title || "Desktop"; pt: 14 } Sub { visible: text; text: wn.act?.appId ?? "" } }
        Btn { visible: !!wn.act; h: 34; flat: true; icon: "close"; onClicked: { wn.act.close(); root.bar.close() } }
      }
      ClippingRectangle {
        visible: shot.hasContent
        Layout.fillWidth: true; radius: 12; color: Theme.card
        implicitHeight: shot.sourceSize.width > 0 ? Math.min(420, 400 * shot.sourceSize.height / shot.sourceSize.width) : 225
        ScreencopyView {
          id: shot
          readonly property real r: sourceSize.width > 0 ? sourceSize.height / sourceSize.width : 1
          anchors.centerIn: parent; height: parent.height; width: Math.min(parent.width, height / r)
          captureSource: wn.act; live: true
        }
      }
    }
  }
  // Volume and brightness at the edge of the frame.
  Component {
    id: levels
    Along {
      id: lv
      vertical: true
      readonly property var screen: Bright.screens.find((s) => s.name === root.bar.screen?.name) ?? null
      Component.onCompleted: Bright.look()
      spacing: 12
      Level { label: "Volume"; icon: Sys.volumeIcon; to: Sys.maxVolume; value: Sys.muted ? 0 : Sys.volume; onMoved: (v) => Sys.setVolume(v) }
      Level { visible: !!Sys.mic?.audio; label: "Microphone"; icon: Sys.mic?.audio?.muted ? "mic_off" : "mic"; value: Sys.mic?.audio?.volume ?? 0; onMoved: (v) => Sys.mic.audio.volume = v }
      Level { visible: !!lv.screen; label: "Brightness"; icon: "brightness_medium"; value: lv.screen?.v ?? 0; onMoved: (v) => Bright.set(lv.screen.id, v) }
    }
  }
  Component {
    id: notices
    ListView {
      id: list
      property real kept: 80                // so it doesn't collapse while it closes
      onContentHeightChanged: if (Notifs.popups.length && contentHeight > 0) kept = contentHeight
      implicitWidth: 408; implicitHeight: kept
      width: implicitWidth; height: implicitHeight
      spacing: 12; interactive: false
      model: ScriptModel { values: Notifs.popups }
      delegate: FrameNotif {
        id: card
        required property var modelData
        list: [modelData]; width: ListView.view.width
        onClosed: Notifs.hide(modelData)
        HoverHandler { id: hov }
        Timer { running: !hov.hovered && !card.critical && !card.wide; interval: Cfg.o.notif.time * 1000; onTriggered: Notifs.hide(card.modelData) }
      }
      add: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.ms(220) } }
      displaced: Transition { Move { property: "y"; base: 340 } NumberAnimation { property: "opacity"; to: 1; duration: Theme.ms(120) } }
    }
  }
  // The bottom corner: keep awake, recording and toggles.
  Component { id: tools; FrameTools { bar: root.bar; width: 408 } }
}
