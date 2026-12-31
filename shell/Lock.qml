import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Services.Pam
import Quickshell.Services.UPower

// The shell's own lock screen. The login screen (sddm/Main.qml) looks the same: change both. The compositor keeps the session covered even if the shell stops.
// If this file can't load (Quickshell built without PAM), Sys.lock() uses hyprlock instead.
Scope {
  id: root
  property string typed: ""
  property string note: ""
  property bool wrong: false
  property string confirm: ""       // restart or poweroff waiting for a second click
  Timer { id: disarm; interval: 3000; onTriggered: root.confirm = "" }
  readonly property bool busy: pam.active
  property string who: Quickshell.env("USER") ?? ""      // or your real name, if the account has one
  Process { running: true; command: ["sh", "-c", "getent passwd \"$(id -u)\" | cut -d: -f5 | cut -d, -f1"]; stdout: StdioCollector { onStreamFinished: if (text.trim()) root.who = text.trim() } }
  Component.onCompleted: Sys.canLock = true
  Component.onDestruction: Sys.canLock = false
  function submit() { if (pam.active || !typed) return; note = ""; wrong = false; if (!pam.start()) { note = "Couldn't check the password"; wrong = true } }
  Connections { target: Sys; function onLockedChanged() { root.typed = ""; root.note = ""; root.wrong = false; root.confirm = "" } }
  PamContext {
    id: pam
    config: Cfg.o.lock.pam
    onPamMessage: { if (responseRequired) { respond(root.typed) } else if (message) root.note = message }
    onCompleted: (result) => {
      root.typed = ""
      if (result === PamResult.Success) { root.note = ""; Sys.locked = false }
      else { root.wrong = true; root.note = result === PamResult.MaxTries ? "Too many tries. Wait a little" : "That didn't work. Try again" }
    }
  }
  WlSessionLock {
    locked: Sys.locked
    WlSessionLockSurface {
      id: win
      color: Theme.bg
      Item {
        id: page
        anchors.fill: parent
        property real t: 0
        Component.onCompleted: { t = 1; input.forceActiveFocus() }
        Behavior on t { NumberAnimation { duration: Theme.ms(500); easing.type: Easing.OutCubic } }
        Image { id: pic; anchors.fill: parent; visible: false; source: Walls.still ? "file://" + Walls.still : ""; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(960, 540) }
        MultiEffect { anchors.fill: parent; source: pic; visible: pic.status === Image.Ready; autoPaddingEnabled: false; blurEnabled: Cfg.o.lock.blur > 0; blurMax: 48; blur: Cfg.o.lock.blur / 100 * page.t; brightness: -0.18 }
        MouseArea { anchors.fill: parent; onClicked: input.forceActiveFocus() }
        SystemClock { id: now; precision: SystemClock.Minutes }

        Column {
          id: top
          anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: parent.height * 0.13 + (1 - page.t) * 40 }
          opacity: page.t
          Row {
            anchors.horizontalCenter: parent.horizontalCenter; spacing: 18
            Repeater {
              model: Qt.formatDateTime(now.date, Cfg.o.bar.clock.replace(":ss", "")).replace(/ ?[ap]m/i, "").split(":")
              Item {
                required property string modelData
                required property int index
                width: 220; height: 220
                MShape { anchors.fill: parent; color: parent.index ? Theme.thirdC : Theme.primaryC; turn: page.t * 40 * (parent.index ? -1 : 1); Behavior on turn { Move { base: 900 } } }
                Txt { anchors.centerIn: parent; text: parent.modelData.padStart(2, "0"); font.pixelSize: 108; weight: Font.Bold; color: parent.index ? Theme.thirdInk : Theme.primaryInk }
              }
            }
          }
          Item { width: 1; height: 18 }
          Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter; width: day.implicitWidth + 40; height: 46; radius: 23; color: Theme.bg
            Txt { id: day; anchors.centerIn: parent; text: Qt.formatDate(now.date, "dddd d MMMM") + (Weather.ok ? ",  " + Weather.now.t + "° " + Weather.text.toLowerCase() : ""); step: 2; weight: Font.DemiBold }
          }
        }

        // You, as on the dashboard. Left out when the screen is too low for it.
        Column {
          id: me
          visible: page.height >= 700
          anchors.horizontalCenter: parent.horizontalCenter
          y: Math.max(page.height * 0.13 + top.height + 24, page.height / 2 - 30); spacing: 14; opacity: page.t
          Item {
            anchors.horizontalCenter: parent.horizontalCenter; width: 112; height: 112
            Form { anchors.fill: parent; kind: "pill"; color: Theme.ctl }
            Icon { visible: face.status !== Image.Ready; anchors.centerIn: parent; name: "person"; on: true; size: 63; color: Theme.dim }
            Item { id: cut; anchors.fill: parent; visible: false; layer.enabled: true; layer.smooth: true; Form { anchors.fill: parent; crisp: false; kind: "pill"; color: "black" } }
            Image { id: face; anchors.fill: parent; visible: false; cache: false; source: Sys.face; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(224, 224); asynchronous: true }
            MultiEffect { visible: face.status === Image.Ready; anchors.fill: parent; source: face; maskEnabled: true; maskSource: cut; maskThresholdMin: 0.5; maskSpreadAtMin: 1 }
          }
          Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter; width: whoT.implicitWidth + 36; height: whoT.implicitHeight + 16; radius: height / 2; color: Theme.bg
            Txt { id: whoT; anchors.centerIn: parent; text: root.who; step: 2; weight: Font.Bold }
          }
        }

        // Password: one Material shape for each letter.
        Rectangle {
          id: field
          anchors { horizontalCenter: parent.horizontalCenter; top: me.visible ? me.bottom : parent.verticalCenter; topMargin: me.visible ? 14 : 90 }
          width: Math.max(300, Math.min(560, dots.implicitWidth + 130)); height: 68; radius: 34; color: root.wrong ? Theme.badC : Theme.bg
          Behavior on width { Move { base: 260 } }
          Behavior on color { ColorAnimation { duration: Theme.ms(200) } }
          property real shake: 0
          transform: Translate { x: field.shake }
          SequentialAnimation { id: no; loops: 2; NumberAnimation { target: field; property: "shake"; to: 12; duration: Theme.ms(50) } NumberAnimation { target: field; property: "shake"; to: -12; duration: Theme.ms(90) } NumberAnimation { target: field; property: "shake"; to: 0; duration: Theme.ms(50) } }
          Connections { target: root; function onWrongChanged() { if (root.wrong) no.restart() } }
          Icon { x: 22; anchors.verticalCenter: parent.verticalCenter; name: root.busy ? "hourglass_top" : "lock"; on: true; color: Theme.dim }
          Txt { visible: !root.typed; anchors.centerIn: parent; text: root.busy ? "Checking…" : "Password"; color: root.wrong ? Theme.badInk : Theme.dim }
          Item {
            anchors { left: parent.left; right: parent.right; leftMargin: 56; rightMargin: 66; top: parent.top; bottom: parent.bottom }
            clip: true
            Row {
              id: dots
              x: Math.min((parent.width - width) / 2, parent.width - width); anchors.verticalCenter: parent.verticalCenter; spacing: 6
              Repeater {
                model: root.typed.length
                MShape { required property int index; size: 20; kind: ["cookie", "clover", "sunny", "burst", "circle"][index * 7 % 5]; color: [Theme.accent, Theme.third, Theme.fg][index % 3]; scale: 0; Component.onCompleted: scale = 1; Behavior on scale { Move { base: 240 } } }
              }
            }
          }
          Btn { anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } h: 48; on: root.typed.length > 0; icon: "arrow_forward"; Accessible.name: "Unlock"; onClicked: root.submit() }
          TextInput {
            id: input
            width: 1; height: 1; opacity: 0; focus: true; echoMode: TextInput.Password; enabled: !root.busy
            onEnabledChanged: if (enabled) forceActiveFocus()
            text: root.typed
            onTextEdited: { root.typed = text; root.wrong = false }
            onAccepted: root.submit()
            Keys.onEscapePressed: root.typed = ""
          }
        }
        Txt { anchors { horizontalCenter: parent.horizontalCenter; top: field.bottom; topMargin: 14 } text: root.note || (Sys.layouts.length > 1 ? "Keyboard: " + (Sys.layouts[Sys.layoutNow] ?? "").toUpperCase() : ""); color: "#ffffff"; weight: Font.Medium }

        // Music, on the left.
        Rectangle {
          id: song
          readonly property var p: Media.player
          visible: Cfg.o.lock.media && !!p
          anchors { left: parent.left; bottom: parent.bottom; margins: 32 }
          width: 400; height: 108; radius: 32; color: Theme.bg
          ClippingRectangle { x: 14; y: 14; width: 80; height: 80; radius: 22; color: Theme.thirdC; Icon { anchors.centerIn: parent; name: "music_note"; size: 34; on: true; color: Theme.thirdInk } Image { anchors.fill: parent; source: song.p?.trackArtUrl ?? ""; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(160, 160); asynchronous: true } }
          Column { x: 110; anchors.verticalCenter: parent.verticalCenter; width: 150; Txt { width: parent.width; text: song.p?.trackTitle ?? ""; weight: Font.Bold } Txt { width: parent.width; text: song.p?.trackArtist ?? ""; step: -2; color: Theme.dim } }
          Row { anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } spacing: 4
            Btn { h: 48; on: true; square: song.p?.isPlaying ?? false; icon: song.p?.isPlaying ? "pause" : "play_arrow"; onClicked: song.p.togglePlaying() }
            Btn { h: 48; icon: "skip_next"; onClicked: song.p.next() } }
        }
        Row {
          anchors { right: parent.right; bottom: parent.bottom; margins: 32 }
          spacing: 8
          Rectangle { visible: Cfg.o.lock.notifs && Notifs.count > 0; width: nr.implicitWidth + 36; height: 52; radius: 26; color: Theme.bg; Row { id: nr; anchors.centerIn: parent; spacing: 8; Icon { name: "notifications"; on: true; color: Theme.accent; anchors.verticalCenter: parent.verticalCenter } Txt { text: Notifs.count === 1 ? "1 notification" : Notifs.count + " notifications"; step: -1; weight: Font.Medium; anchors.verticalCenter: parent.verticalCenter } } }
          Rectangle { visible: UPower.displayDevice?.isLaptopBattery ?? false; width: 92; height: 52; radius: 26; color: Theme.bg; Txt { anchors.centerIn: parent; text: Math.round((UPower.displayDevice?.percentage ?? 0) * 100) + "%"; weight: Font.Bold } }
          Btn { h: 52; icon: "bedtime"; Accessible.name: "Sleep"; onClicked: { root.confirm = ""; Sys.sh("systemctl suspend") } }
          Btn {
            h: 52; on: root.confirm === "reboot"; icon: "restart_alt"
            text: root.confirm === "reboot" ? "Again?" : ""
            Accessible.name: root.confirm === "reboot" ? "Click again to restart" : "Restart"
            onClicked: {
              if (root.confirm === "reboot") Sys.sh("systemctl reboot")
              else { root.confirm = "reboot"; disarm.restart() }
            }
          }
          Btn {
            h: 52; danger: true; on: root.confirm === "poweroff"; icon: "power_settings_new"
            text: root.confirm === "poweroff" ? "Again?" : ""
            Accessible.name: root.confirm === "poweroff" ? "Click again to shut down" : "Shut down"
            onClicked: {
              if (root.confirm === "poweroff") Sys.sh("systemctl poweroff")
              else { root.confirm = "poweroff"; disarm.restart() }
            }
          }
        }
      }
    }
  }
}
