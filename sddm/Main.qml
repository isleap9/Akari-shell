import QtQuick
import QtQuick.Effects

// The login screen. SDDM provides sddm, userModel, sessionModel, keyboard, config and primaryScreen.
Rectangle {
  id: root
  width: 1920; height: 1080
  color: config.bg

  readonly property string family: Qt.fontFamilies().includes(config.font) ? config.font : text0.name
  readonly property int radius0: Number(config.radius)
  property int userIndex: Math.max(0, userModel.lastIndex)
  property int sessionIndex: -1
  property bool busy: false
  property string message: ""
  readonly property var users: people.items
  readonly property var sessions: sess.items
  readonly property var user: users[userIndex] ?? null
  // userModel lists nobody on some setups; then the name is typed.
  readonly property bool typed: users.length === 0
  readonly property string login: typed ? name.text : user?.name ?? ""

  FontLoader { id: text0; source: "fonts/GoogleSans.ttf" }
  FontLoader { id: icons; source: "fonts/MaterialSymbolsRounded.ttf" }

  // Copies a model into a plain list, so names can be read by index.
  component Reader: Instantiator {
    property var items: []
    delegate: QtObject {
      required property var model
      required property int index
    }
    function read() { const out = []; for (let i = 0; i < count; i++) if (objectAt(i)) out.push({ name: objectAt(i).model.name, real: objectAt(i).model.realName ?? "" }); items = out }
    onObjectAdded: read()
    onObjectRemoved: read()
  }
  Reader { id: people; model: userModel }
  Reader { id: sess; model: sessionModel; onItemsChanged: root.pickSession() }
  function pickSession() {
    const sessions = sess.items
    if (!sessions || !sessions.length) return
    // The last one used, else Hyprland, else the first.
    const h = sessions.findIndex((s) => s.name === "Hyprland"), l = sessionModel.lastIndex
    sessionIndex = l > 0 && l < sessions.length ? l : h >= 0 ? h : 0
  }
  function submit() {
    if (busy || !login) return
    busy = true; message = ""
    sddm.login(login, pass.text, Math.max(0, sessionIndex))
  }
  Connections {
    target: sddm
    function onLoginSucceeded() { leave.start() }
    function onLoginFailed() { root.busy = false; root.message = "That didn't work. Try again"; pass.text = ""; shake.restart(); pass.forceActiveFocus() }
    function onInformationMessage(message) { root.message = message }
  }

  component T: Text { property int weight: Font.Normal; readonly property bool axis: root.family === text0.name; color: config.fg; font.family: root.family; font.weight: axis ? Font.Normal : weight; font.variableAxes: axis ? ({ wght: weight }) : ({}); renderType: Text.NativeRendering; font.pixelSize: 15; textFormat: Text.PlainText; elide: Text.ElideRight }
  component I: Text { property int size: 22; color: config.fg; font.family: icons.name; font.pixelSize: size; font.variableAxes: ({ FILL: 1, wght: 400, opsz: 24, GRAD: 0 }); renderType: Text.NativeRendering; textFormat: Text.PlainText }
  component Pill: Rectangle {
    id: pill
    property string icon
    property string label
    property bool solid: false
    readonly property color tone: solid ? config.ink : config.fg
    signal clicked()
    implicitHeight: 44; implicitWidth: label ? row.implicitWidth + 32 : 44
    radius: tap.pressed ? 14 : height / 2
    color: solid ? config.accent : hov.hovered || activeFocus ? config.ctl : "transparent"
    border.width: activeFocus ? 2 : 0; border.color: config.accent
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Keys.onReturnPressed: clicked()
    Keys.onSpacePressed: clicked()
    Behavior on radius { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
    Behavior on color { ColorAnimation { duration: 160 } }
    Row {
      id: row
      anchors.centerIn: parent; spacing: 8
      I { visible: pill.icon; text: pill.icon; color: pill.tone; anchors.verticalCenter: parent.verticalCenter }
      T { visible: pill.label; text: pill.label; color: pill.tone; weight: Font.Medium; anchors.verticalCenter: parent.verticalCenter }
    }
    HoverHandler { id: hov; cursorShape: Qt.PointingHandCursor }
    TapHandler { id: tap; onTapped: pill.clicked() }
  }

  Image {
    id: wall
    anchors.fill: parent
    source: config.background
    fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(root.width, root.height)
    visible: false
  }
  MultiEffect {
    anchors.fill: parent
    source: wall; visible: wall.status === Image.Ready
    blurEnabled: Number(config.blur) > 0; blur: 1; blurMax: Math.max(2, Number(config.blur)); autoPaddingEnabled: false
  }
  Rectangle { anchors.fill: parent; visible: wall.status === Image.Ready; color: "black"; opacity: Number(config.dim) / 100 }

  Item {
    id: stage
    anchors.fill: parent
    visible: primaryScreen
    NumberAnimation on opacity { from: 0; to: 1; duration: 500; easing.type: Easing.OutCubic }
    NumberAnimation { id: leave; target: stage; property: "opacity"; to: 0; duration: 220 }

    Timer { interval: 1000; running: true; repeat: true; triggeredOnStart: true; onTriggered: { const d = new Date(); time.text = Qt.formatTime(d, config.clock); date.text = Qt.formatDate(d, "dddd d MMMM") } }
    Column {
      anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: parent.height * 0.16 }
      T { id: time; anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: 132; weight: Font.Bold; font.features: ({ tnum: 1 }) }
      T { id: date; anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: 22; weight: Font.Medium }
    }

    // The island: who you are, and your password.
    Rectangle {
      id: island
      width: 400; height: body.implicitHeight + 40
      anchors.horizontalCenter: parent.horizontalCenter
      y: parent.height * 0.56
      radius: root.radius0; color: config.bg
      Behavior on height { NumberAnimation { duration: 320; easing.type: Easing.OutBack } }
      transform: Translate { id: nudge }
      SequentialAnimation {
        id: shake
        NumberAnimation { target: nudge; property: "x"; to: 14; duration: 60 }
        NumberAnimation { target: nudge; property: "x"; to: -12; duration: 80 }
        NumberAnimation { target: nudge; property: "x"; to: 0; duration: 320; easing.type: Easing.OutElastic }
      }
      Column {
        id: body
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 20 }
        spacing: 14
        Row {
          visible: !root.typed
          spacing: 14
          Rectangle { width: 48; height: 48; radius: 24; color: config.accent; T { anchors.centerIn: parent; text: (root.user?.real || root.user?.name || "?").charAt(0).toUpperCase(); font.pixelSize: 22; weight: Font.Bold; color: config.ink } }
          Column {
            anchors.verticalCenter: parent.verticalCenter
            T { width: 180; text: root.user?.real || root.user?.name || ""; font.pixelSize: 18; weight: Font.Bold }
            T { width: 180; visible: text; text: config.greeting || ""; font.pixelSize: 13; color: config.dimText }
          }
          Pill { visible: root.users.length > 1; anchors.verticalCenter: parent.verticalCenter; label: "Switch"; icon: "group"; onClicked: { root.userIndex = (root.userIndex + 1) % root.users.length; pass.text = ""; pass.forceActiveFocus() } }
        }
        Rectangle {
          visible: root.typed
          width: parent.width; height: 52; radius: 26; color: config.card
          TextInput { id: name; anchors { fill: parent; leftMargin: 20; rightMargin: 20 } verticalAlignment: TextInput.AlignVCenter; color: config.fg; font.family: root.family; font.pixelSize: 15; clip: true; activeFocusOnTab: true; onAccepted: pass.forceActiveFocus(); T { visible: !name.text; anchors.fill: parent; verticalAlignment: Text.AlignVCenter; text: "User name"; color: config.dimText } }
        }
        Rectangle {
          width: parent.width; height: 52; radius: 26; color: config.card
          border.width: pass.activeFocus ? 2 : 0; border.color: root.message && !root.busy ? config.bad : config.accent
          TextInput {
            id: pass
            anchors { fill: parent; leftMargin: 20; rightMargin: 60 }
            verticalAlignment: TextInput.AlignVCenter; clip: true; focus: true; activeFocusOnTab: true
            color: config.fg; font.family: root.family; font.pixelSize: 16
            selectionColor: config.accent; selectedTextColor: config.ink
            echoMode: TextInput.Password; passwordCharacter: "●"; font.letterSpacing: text ? 3 : 0
            enabled: !root.busy
            onAccepted: root.submit()
            T { visible: !pass.text; anchors.fill: parent; verticalAlignment: Text.AlignVCenter; text: "Password"; color: config.dimText; font.letterSpacing: 0 }
          }
          Pill { anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter } solid: true; icon: root.busy ? "more_horiz" : "arrow_forward"; Accessible.name: "Log in"; onClicked: root.submit() }
        }
        T { visible: text; width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; font.pixelSize: 13; text: root.message || (keyboard.capsLock ? "Caps Lock is on" : ""); color: root.message ? config.bad : config.dimText }
      }
    }

    Rectangle {
      anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 28 }
      width: tools.implicitWidth + 12; height: 56; radius: 28; color: config.bg
      Row {
        id: tools
        anchors.centerIn: parent; spacing: 4
        Pill { visible: root.sessions.length > 0; icon: "desktop_windows"; label: root.sessions[root.sessionIndex]?.name ?? ""; onClicked: root.sessionIndex = (root.sessionIndex + 1) % root.sessions.length }
        Pill { visible: keyboard.layouts.length > 1; icon: "keyboard"; label: keyboard.layouts[keyboard.currentLayout]?.shortName ?? ""; onClicked: keyboard.currentLayout = (keyboard.currentLayout + 1) % keyboard.layouts.length }
        Pill { visible: sddm.canSuspend; icon: "bedtime"; Accessible.name: "Sleep"; onClicked: sddm.suspend() }
        Pill { visible: sddm.canReboot; icon: "restart_alt"; Accessible.name: "Restart"; onClicked: sddm.reboot() }
        Pill { visible: sddm.canPowerOff; icon: "power_settings_new"; Accessible.name: "Shut down"; onClicked: sddm.powerOff() }
      }
    }
  }
  Component.onCompleted: { if (primaryScreen) (typed ? name : pass).forceActiveFocus() }
}
