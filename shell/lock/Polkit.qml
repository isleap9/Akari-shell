import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Polkit
import qs.core
import qs.ui

// The shell's own authentication agent. A policy request opens an Expressive card over a blurred scrim.
// The field follows the lock screen: a shape for each character, and a shake when the password is wrong.
Scope {
  id: root
  readonly property var flow: agent.isActive ? agent.flow : null
  readonly property bool busy: !!flow && !flow.isResponseRequired
  readonly property bool password: !(flow?.responseVisible ?? false)
  readonly property bool canSubmit: !!flow && flow.isResponseRequired && typed.length > 0
  readonly property string message: (flow?.message ?? "").trim() || "Authentication required"
  readonly property string promptText: {
    const p = (flow?.inputPrompt ?? "").trim().replace(/[:\s]+$/, "")
    return p || (password ? "Password" : "Enter your response")
  }
  readonly property string note: {
    if (!flow) return ""
    const extra = (flow.supplementaryMessage ?? "").trim()
    if (extra) return extra
    return wrong ? "That didn't work. Try again." : ""
  }
  readonly property bool noteIsError: wrong || (flow?.supplementaryIsError ?? false)
  property bool up: false
  property bool wrong: false
  property string typed: ""
  property var target: null

  function glyph() {
    const n = (flow?.iconName ?? "").toLowerCase()
    return busy ? "hourglass_top" : n.includes("fingerprint") ? "fingerprint" : n.includes("key") ? "key" : "lock"
  }
  function submit() {
    if (!canSubmit) return
    const value = typed
    typed = ""
    wrong = false
    flow.submit(value)
    Qt.callLater(() => input.forceActiveFocus())
  }
  function cancel() { flow?.cancelAuthenticationRequest() }

  onFlowChanged: {
    if (flow) {
      target = Quickshell.screens.find((s) => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0] ?? null
      typed = ""
      wrong = false
      up = true
    } else {
      up = false
      typed = ""
      wrong = false
    }
  }

  Connections {
    target: root.flow
    function onAuthenticationFailed() {
      root.typed = ""
      root.wrong = true
      shake.restart()
      Qt.callLater(() => input.forceActiveFocus())
    }
    function onIsResponseRequiredChanged() {
      if (root.flow?.isResponseRequired) {
        root.typed = ""
        Qt.callLater(() => input.forceActiveFocus())
      }
    }
    function onInputPromptChanged() { root.typed = "" }
    function onSelectedIdentityChanged() { root.typed = ""; root.wrong = false }
  }

  PolkitAgent { id: agent }

  PanelWindow {
    id: win
    screen: root.target ?? Quickshell.screens[0] ?? null
    visible: root.up
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    WlrLayershell.namespace: "akari-polkit"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: root.up ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    Timer { id: focus; interval: 60; onTriggered: if (root.up) input.forceActiveFocus() }
    Connections {
      target: root
      function onUpChanged() {
        if (!root.up) return
        card.opacity = 0; card.scale = 0.92; slide.y = 22; dim.opacity = 0
        intro.restart()
        focus.restart()
      }
    }
    ParallelAnimation {
      id: intro
      Move { target: card; property: "scale"; from: 0.92; to: 1; base: 340 }
      Move { target: slide; property: "y"; from: 22; to: 0; base: 340 }
      NumberAnimation { target: card; property: "opacity"; from: 0; to: 1; duration: Theme.ms(200); easing.type: Easing.OutCubic }
      NumberAnimation { target: dim; property: "opacity"; from: 0; to: 0.46; duration: Theme.ms(240); easing.type: Easing.OutCubic }
    }

    Rectangle { id: dim; anchors.fill: parent; color: Theme.scrim; opacity: 0 }
    MouseArea {
      anchors.fill: parent
      acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
      onClicked: if (root.up) input.forceActiveFocus()
    }

    Rectangle {
      id: card
      anchors.centerIn: parent
      width: Math.min(520, win.width - 48)
      height: body.implicitHeight + 58
      radius: Math.min(44, Math.max(16, Theme.radius + 8))
      color: Theme.high
      border.width: Cfg.o.look.border ? 1 : 0
      border.color: Theme.faint
      opacity: 0
      scale: 0.92
      transformOrigin: Item.Center
      transform: Translate { id: slide; y: 22 }
      Behavior on height { NumberAnimation { duration: Theme.ms(220); easing.type: Easing.OutCubic } }

      ColumnLayout {
        id: body
        x: 36; y: 30
        width: parent.width - 72
        spacing: 14

        Item {
          Layout.alignment: Qt.AlignHCenter
          implicitWidth: 112; implicitHeight: 92
          MShape { anchors.centerIn: parent; size: 92; kind: root.wrong ? "burst" : Cfg.o.look.shape; color: root.wrong ? Theme.badC : Theme.primaryC }
          MShape { x: 0; y: 6; size: 16; kind: "sunny"; color: Theme.third; opacity: 0.85; turn: -18 }
          MShape { x: 97; y: 65; size: 13; kind: "circle"; color: Theme.second; opacity: 0.7 }
          Icon { anchors.centerIn: parent; name: root.glyph(); size: 42; on: true; color: root.wrong ? Theme.badInk : Theme.primaryInk }
        }

        Txt {
          Layout.fillWidth: true
          horizontalAlignment: Text.AlignHCenter
          text: root.message
          step: 9
          weight: Font.DemiBold
          wrapMode: Text.Wrap
        }

        Item {
          Layout.fillWidth: true
          visible: (root.flow?.identities.length ?? 0) > 0
          implicitHeight: 36
          Row {
            id: accounts
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 8
            Repeater {
              model: root.flow?.identities ?? []
              Rectangle {
                id: chip
                required property var modelData
                readonly property bool selected: root.flow?.selectedIdentity === modelData
                implicitWidth: chipRow.implicitWidth + 26
                implicitHeight: 36
                radius: 18
                color: selected ? Theme.secondC : Theme.low
                border.width: selected ? 0 : 1
                border.color: Theme.faint
                Accessible.role: Accessible.Button
                Accessible.name: (chip.modelData?.isGroup ? "Group " : "Account ") + (chip.modelData?.displayName || chip.modelData?.string || "")
                Behavior on color { ColorAnimation { duration: Theme.ms(180) } }
                Row {
                  id: chipRow
                  anchors.centerIn: parent
                  spacing: 6
                  Icon { name: chip.modelData?.isGroup ? "group" : "person"; size: 18; on: chip.selected; color: chip.selected ? Theme.secondInk : Theme.dim }
                  Txt { text: chip.modelData?.displayName || chip.modelData?.string || ""; step: -1; weight: chip.selected ? Font.DemiBold : Font.Medium; color: chip.selected ? Theme.secondInk : Theme.fg }
                }
                Ripple { visible: accounts.count > 1; area: chipMouse; ink: chip.selected ? Theme.secondInk : Theme.fg }
                MouseArea {
                  id: chipMouse
                  anchors.fill: parent
                  enabled: accounts.count > 1
                  hoverEnabled: enabled
                  cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                  onClicked: {
                    if (!root.flow || root.flow.selectedIdentity === chip.modelData) return
                    root.flow.selectedIdentity = chip.modelData
                    root.typed = ""
                    root.wrong = false
                    Qt.callLater(() => input.forceActiveFocus())
                  }
                }
              }
            }
          }
        }

        Rectangle {
          id: field
          readonly property color ink: root.wrong ? Theme.badInk : Theme.fg
          Layout.fillWidth: true
          implicitHeight: 64
          radius: 32
          color: root.wrong ? Theme.badC : Theme.low
          border.width: input.activeFocus ? 2 : 1
          border.color: root.wrong ? Theme.bad : input.activeFocus ? Theme.accent : Theme.faint
          transform: Translate { id: jolt; x: 0 }
          Behavior on color { ColorAnimation { duration: Theme.ms(180) } }
          Behavior on border.color { ColorAnimation { duration: Theme.ms(180) } }
          SequentialAnimation {
            id: shake
            loops: 2
            NumberAnimation { target: jolt; property: "x"; to: 12; duration: Theme.ms(50) }
            NumberAnimation { target: jolt; property: "x"; to: -12; duration: Theme.ms(90) }
            NumberAnimation { target: jolt; property: "x"; to: 0; duration: Theme.ms(50) }
          }
          Icon { x: 22; anchors.verticalCenter: parent.verticalCenter; name: root.glyph(); size: 24; on: true; color: root.wrong ? Theme.badInk : Theme.dim }
          Txt {
            visible: root.typed.length === 0
            anchors.centerIn: parent
            width: parent.width - 132
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            text: root.busy ? "Checking…" : root.promptText
            color: root.wrong ? Theme.badInk : Theme.dim
          }
          TextInput {
            id: input
            anchors { left: parent.left; right: parent.right; leftMargin: 58; rightMargin: 62; verticalCenter: parent.verticalCenter }
            horizontalAlignment: TextInput.AlignHCenter
            verticalAlignment: TextInput.AlignVCenter
            opacity: root.password ? 0 : 1
            focus: true
            activeFocusOnTab: true
            readOnly: !(root.flow?.isResponseRequired ?? false)
            clip: true
            selectByMouse: false
            echoMode: root.password ? TextInput.Password : TextInput.Normal
            color: field.ink
            selectionColor: Theme.accent
            selectedTextColor: Theme.ink
            font.family: Theme.font
            font.pixelSize: Theme.size
            text: root.typed
            onTextEdited: { root.typed = text; if (root.wrong) root.wrong = false }
            onAccepted: root.submit()
            Keys.onEscapePressed: root.cancel()
          }
          Item {
            visible: root.password && root.typed.length > 0
            anchors { left: parent.left; right: parent.right; leftMargin: 54; rightMargin: 64; top: parent.top; bottom: parent.bottom }
            clip: true
            Row {
              id: dots
              x: Math.min((parent.width - width) / 2, parent.width - width)
              anchors.verticalCenter: parent.verticalCenter
              spacing: 6
              Repeater {
                model: root.password ? root.typed.length : 0
                MShape {
                  required property int index
                  size: 18
                  kind: ["cookie", "clover", "sunny", "burst", "circle"][index * 7 % 5]
                  color: root.wrong ? Theme.badInk : [Theme.accent, Theme.third, Theme.fg][index % 3]
                  scale: 0
                  Component.onCompleted: scale = 1
                  Behavior on scale { Move { base: 240 } }
                }
              }
            }
          }
          MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton
            cursorShape: Qt.IBeamCursor
            onClicked: input.forceActiveFocus()
          }
          Btn {
            anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
            h: 48
            on: root.canSubmit
            enabled: root.canSubmit
            icon: "arrow_forward"
            Accessible.name: "Authenticate"
            onClicked: root.submit()
          }
        }

        Rectangle {
          visible: root.note.length > 0
          Layout.fillWidth: true
          implicitHeight: noteRow.implicitHeight + 18
          radius: 16
          color: root.noteIsError ? Theme.badC : Theme.low
          RowLayout {
            id: noteRow
            anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: 14; rightMargin: 14; topMargin: 9 }
            spacing: 8
            Icon { Layout.alignment: Qt.AlignTop; name: root.noteIsError ? "error" : "info"; size: 18; color: root.noteIsError ? Theme.badInk : Theme.accent }
            Txt {
              Layout.fillWidth: true
              text: root.note
              step: -1
              color: root.noteIsError ? Theme.badInk : Theme.fg
              wrapMode: Text.Wrap
            }
          }
        }

        Item {
          Layout.fillWidth: true
          implicitHeight: 44
          Txt {
            anchors { left: parent.left; verticalCenter: parent.verticalCenter }
            visible: !!root.flow?.isResponseRequired
            text: "Press Enter to continue"
            step: -2
            color: Theme.dim
          }
          Btn {
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            h: 44
            flat: true
            ink: Theme.accent
            text: "Cancel"
            icon: "close"
            onClicked: root.cancel()
          }
        }
      }
    }
  }
}
