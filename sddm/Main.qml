import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import "Forms.js" as Forms      // a link to the shell's own; install.sh copies the file

// The login screen, made to look like the shell's lock screen (LockFace.qml). SDDM provides sddm, userModel, sessionModel, keyboard, config and primaryScreen.
Rectangle {
  id: root
  width: 1920; height: 1080
  color: config.bg

  readonly property string family: Qt.fontFamilies().includes(config.font) ? config.font : text0.name
  property int userIndex: Math.max(0, userModel.lastIndex)
  property int sessionIndex: -1
  property bool busy: false
  property string message: ""
  property bool wrong: false
  readonly property var users: people.items
  readonly property var sessions: sess.items
  readonly property var user: users[userIndex] ?? null
  // userModel lists nobody on some setups; then the name is typed.
  readonly property bool typed: users.length === 0
  readonly property string login: typed ? name.text : user?.name ?? ""

  // Your picture is the one from the dashboard. The shell copies only its own user's, so others get the plain icon.
  readonly property string face: config.face && login === config.user ? config.face : ""

  // SDDM opens a window for every screen on an X server without a window manager. Nobody gives this one the keyboard
  // there, and SDDM itself asks before the window is up, so typing went nowhere until a click. So ask until we have it.
  // On mirrored screens the windows lie on top of each other, so this one also goes to the front for the first moments.
  readonly property bool awake: Window.active
  // The login goes on the largest screen, and on the main one if they are equal: Qt puts that one first in its list.
  // Not by name, because the same screen can be DP-3 today and DP-4 tomorrow.
  readonly property bool mine: {
    const all = Array.from(Qt.application.screens), area = (o) => o.width * o.height * o.devicePixelRatio * o.devicePixelRatio
    const big = all.reduce((a, b) => a && area(a) >= area(b) ? a : b, null)
    return big && Screen.name ? Screen.name === big.name : primaryScreen
  }
  onMineChanged: if (mine) { asked = 0; toField() }
  property int asked: 0
  Timer { interval: 100; repeat: true; triggeredOnStart: true; running: root.mine && root.asked < (root.awake ? 20 : 100); onTriggered: { root.asked++; root.Window.window?.raise(); if (!root.awake) root.Window.window?.requestActivate() } }
  onAwakeChanged: if (awake) { asked = 0; toField() }
  function toField() { (typed && !name.text ? name : pass).forceActiveFocus() }
  // Letters typed while a button has the focus still go to the password.
  Keys.onPressed: (e) => {
    if (!root.mine || busy || !e.text || e.text < " " || e.text === "\x7f" || e.modifiers & (Qt.ControlModifier | Qt.AltModifier)) return
    toField(); (name.activeFocus ? name : pass).insert((name.activeFocus ? name : pass).length, e.text); e.accepted = true
  }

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
    busy = true; message = ""; wrong = false
    sddm.login(login, pass.text, Math.max(0, sessionIndex))
  }
  Connections {
    target: sddm
    function onLoginSucceeded() { leave.start() }
    function onLoginFailed() { root.busy = false; root.message = "That didn't work. Try again"; root.wrong = true; pass.text = ""; shake.restart(); pass.forceActiveFocus() }
    function onInformationMessage(message) { root.message = message }
  }

  component T: Text { property int weight: Font.Normal; readonly property bool axis: root.family === text0.name; color: config.fg; font.family: root.family; font.weight: axis ? Font.Normal : weight; font.variableAxes: axis ? ({ wght: weight }) : ({}); renderType: Text.NativeRendering; font.pixelSize: 15; textFormat: Text.PlainText; elide: Text.ElideRight }
  component I: Text { property int size: 22; property bool on: true; color: config.fg; font.family: icons.name; font.pixelSize: size; font.variableAxes: ({ FILL: on ? 1 : 0, wght: 400, opsz: 24, GRAD: 0 }); renderType: Text.NativeRendering; textFormat: Text.PlainText }
  // An outline from its distances to the middle, clockwise from the top.
  component Outline: Shape {
    property var reach: []
    property color color
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
      strokeWidth: -1; fillColor: color
      PathPolyline { path: { const n = reach.length, out = []; for (let i = 0; i <= n; i++) { const a = i / n * 2 * Math.PI, r = reach[i % n]; out.push(Qt.point(width / 2 + width * r * Math.sin(a), height / 2 - height * r * Math.cos(a))) } return out } }
    }
  }
  component Form: Outline { property string kind: "pill"; reach: Forms.radii(kind) }
  // The same shapes as MShape.qml.
  component Cookie: Outline {
    property string kind: config.shape
    reach: { const s = ({ cookie: [9, 0.055], clover: [4, 0.13], sunny: [8, 0.085], burst: [12, 0.07], circle: [9, 0] })[kind] ?? [9, 0.055], out = []; for (let i = 0; i < 144; i++) out.push((1 - s[1] + s[1] * Math.cos(s[0] * i / 72 * Math.PI)) / 2); return out }
  }
  component Knob: Rectangle {
    id: knob
    property string icon
    property string label
    property bool solid: false
    property bool danger: false
    readonly property color tone: danger ? config.badInk : solid ? config.ink : config.secondInk
    signal clicked()
    implicitHeight: 52; implicitWidth: label ? row.implicitWidth + 40 : height
    radius: tap.pressed ? height * 0.22 : height / 2
    color: danger ? config.badC : solid ? config.accent : config.secondC
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: label
    Keys.onReturnPressed: clicked()
    Keys.onEnterPressed: clicked()
    Keys.onSpacePressed: clicked()
    Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
    Behavior on color { ColorAnimation { duration: 160 } }
    Rectangle { anchors.fill: parent; radius: parent.radius; color: knob.tone; opacity: tap.pressed ? 0.12 : hov.hovered ? 0.08 : 0 }
    Rectangle { anchors { fill: parent; margins: -3 } radius: parent.radius + 3; color: "transparent"; border.width: 2; border.color: config.accent; visible: knob.activeFocus }
    Row {
      id: row
      anchors.centerIn: parent; spacing: 8
      I { visible: knob.icon; text: knob.icon; size: knob.label ? 22 : Math.round(knob.height * 0.52); on: hov.hovered || knob.solid; color: knob.tone; anchors.verticalCenter: parent.verticalCenter }
      T { visible: knob.label; text: knob.label; color: knob.tone; weight: Font.DemiBold; anchors.verticalCenter: parent.verticalCenter }
    }
    HoverHandler { id: hov; cursorShape: Qt.PointingHandCursor }
    TapHandler { id: tap; onTapped: knob.clicked() }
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
    readonly property real fit: Math.min(1, root.height / 760)      // smaller on a small screen
    width: root.width / fit; height: root.height / fit; scale: fit; transformOrigin: Item.TopLeft
    visible: root.mine
    NumberAnimation on opacity { from: 0; to: 1; duration: 500; easing.type: Easing.OutCubic }
    NumberAnimation { id: leave; target: stage; property: "opacity"; to: 0; duration: 220 }
    TapHandler { onTapped: if (!picker.open) root.toField() }      // it hears the clicks on buttons too

    // The time, in two Material shapes.
    Timer { interval: 1000; running: true; repeat: true; triggeredOnStart: true; onTriggered: { const d = new Date(); if (d.getMinutes() !== styled.date.getMinutes()) styled.date = d; clock.parts = Qt.formatTime(d, config.clock).replace(/ ?[ap]m/i, "").split(":"); day.text = Qt.formatDate(d, "dddd d MMMM") } }
    Column {
      id: top
      anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: parent.height * 0.13 }
      spacing: 18
      // The other clock styles, as in ClockFace.qml.
      Item {
        id: styled
        readonly property string kind: config.clockStyle || "shapes"
        readonly property real s: Math.min(1, stage.height / 1000)
        property date date: new Date()
        readonly property bool more: ["outline", "thin", "words", "fill"].includes(kind)
        visible: more || ["stacked", "line", "analog"].includes(kind)
        anchors.horizontalCenter: parent.horizontalCenter
        width: more ? extra.item?.implicitWidth ?? 0 : kind === "analog" ? 300 * s : kind === "line" ? thin.implicitWidth : Math.max(hh.implicitWidth, mm.implicitWidth)
        height: more ? extra.item?.implicitHeight ?? 0 : kind === "analog" ? 300 * s : kind === "line" ? 150 * s : 316 * s
        Loader { id: extra; active: styled.more; sourceComponent: ClockMore { kind: styled.kind; parts: clock.parts; date: styled.date; s: styled.s; one: config.clockOne; two: config.clockTwo; family: root.family; axis: root.family === text0.name } }
        component Digits: T { visible: styled.kind === "stacked"; font.pixelSize: 208 * styled.s; font.features: ({ tnum: 1 }); weight: Font.Black; anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.top } }
        Digits { id: hh; text: (clock.parts[0] ?? "").padStart(2, "0"); color: config.clockOne; anchors.verticalCenterOffset: 78 * styled.s }
        Digits { id: mm; text: clock.parts[1] ?? ""; color: config.clockTwo; anchors.verticalCenterOffset: 238 * styled.s }
        T { id: thin; visible: styled.kind === "line"; anchors.centerIn: parent; text: clock.parts.join(":"); font.pixelSize: 160 * styled.s; font.features: ({ tnum: 1 }); weight: Font.Normal; color: config.clockOne }
        Item {
          visible: styled.kind === "analog"; anchors.fill: parent
          Cookie { anchors.fill: parent; color: config.primaryC }
          Repeater {
            model: 12
            Item { required property int index; anchors.centerIn: parent; rotation: index * 30; Rectangle { readonly property real d: (parent.index % 3 ? 6 : 12) * styled.s; x: -d / 2; y: -112 * styled.s - d / 2; width: d; height: d; radius: d / 2; color: config.primaryInk; opacity: parent.index % 3 ? 0.45 : 1 } }
          }
          component Hand: Item { property real long; property real wide; property color color; anchors.centerIn: parent; Rectangle { x: -parent.wide / 2; y: -parent.long; width: parent.wide; height: parent.long + parent.wide / 2; radius: width / 2; color: parent.color } }
          Hand { long: 62 * styled.s; wide: 20 * styled.s; color: config.primaryInk; rotation: (styled.date.getHours() % 12 + styled.date.getMinutes() / 60) * 30 }
          Hand { long: 96 * styled.s; wide: 12 * styled.s; color: config.clockHand; rotation: styled.date.getMinutes() * 6 }
          Rectangle { anchors.centerIn: parent; width: 10 * styled.s; height: width; radius: width / 2; color: config.primaryC }
        }
      }
      Row {
        id: clock
        visible: !styled.visible
        property var parts: ["", ""]
        anchors.horizontalCenter: parent.horizontalCenter; spacing: 18
        Repeater {
          model: 2
          Item {
            required property int index
            width: 220; height: 220
            Cookie { anchors.fill: parent; color: parent.index ? config.thirdC : config.primaryC; rotation: parent.index ? -40 : 40 }
            T { anchors.centerIn: parent; text: (clock.parts[parent.index] ?? "").padStart(2, "0"); font.pixelSize: 108; weight: Font.Bold; color: parent.index ? config.thirdInk : config.primaryInk }
          }
        }
      }
      Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter; width: day.implicitWidth + 40; height: 46; radius: 23; color: config.bg
        T { id: day; anchors.centerIn: parent; font.pixelSize: 17; weight: Font.DemiBold }
      }
    }

    // Who you are, and your password.
    Column {
      anchors.horizontalCenter: parent.horizontalCenter
      y: Math.max(top.y + top.height + 24, parent.height / 2 - 30)
      spacing: 14
      Item {
        visible: !root.typed
        anchors.horizontalCenter: parent.horizontalCenter
        width: 112; height: 112
        Form { anchors.fill: parent; color: config.ctl }
        I { visible: face.status !== Image.Ready; anchors.centerIn: parent; text: "person"; size: 63; color: config.dimText }
        Item { id: cut; anchors.fill: parent; visible: false; layer.enabled: true; layer.smooth: true; Form { anchors.fill: parent; preferredRendererType: Shape.GeometryRenderer; color: "black" } }
        Image { id: face; anchors.fill: parent; visible: false; source: root.face; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(224, 224) }
        MultiEffect { visible: face.status === Image.Ready; anchors.fill: parent; source: face; maskEnabled: true; maskSource: cut; maskThresholdMin: 0.5; maskSpreadAtMin: 1 }
      }
      Rectangle {
        visible: !root.typed
        anchors.horizontalCenter: parent.horizontalCenter
        width: who.implicitWidth + 36; height: who.implicitHeight + 16; radius: Math.min(height / 2, 23); color: config.bg
        Column {
          id: who
          anchors.centerIn: parent
          T { anchors.horizontalCenter: parent.horizontalCenter; width: Math.min(implicitWidth, 360); text: root.user?.real || root.user?.name || ""; font.pixelSize: 17; weight: Font.Bold }
          T { visible: text; anchors.horizontalCenter: parent.horizontalCenter; width: Math.min(implicitWidth, 360); text: config.greeting || ""; font.pixelSize: 13; color: config.dimText }
        }
      }
      Rectangle {
        visible: root.typed
        anchors.horizontalCenter: parent.horizontalCenter
        width: 300; height: 56; radius: 28; color: config.bg
        TextInput { id: name; anchors { fill: parent; leftMargin: 24; rightMargin: 24 } horizontalAlignment: TextInput.AlignHCenter; verticalAlignment: TextInput.AlignVCenter; color: config.fg; font.family: root.family; font.pixelSize: 15; clip: true; activeFocusOnTab: true; onAccepted: pass.forceActiveFocus(); T { visible: !name.text; anchors.centerIn: parent; text: "User name"; color: config.dimText } }
      }
      // One Material shape for each letter.
      Rectangle {
        id: field
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.max(300, Math.min(560, dots.implicitWidth + 130)); height: 68; radius: 34; color: root.wrong ? config.badC : config.bg
        Behavior on width { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
        Behavior on color { ColorAnimation { duration: 200 } }
        transform: Translate { id: nudge }
        SequentialAnimation { id: shake; loops: 2; NumberAnimation { target: nudge; property: "x"; to: 12; duration: 50 } NumberAnimation { target: nudge; property: "x"; to: -12; duration: 90 } NumberAnimation { target: nudge; property: "x"; to: 0; duration: 50 } }
        I { x: 22; anchors.verticalCenter: parent.verticalCenter; text: root.busy ? "hourglass_top" : "lock"; color: root.wrong ? config.badInk : config.dimText }
        T { visible: !pass.text; anchors.centerIn: parent; text: root.busy ? "Checking…" : "Password"; color: root.wrong ? config.badInk : config.dimText }
        Item {
          anchors { fill: parent; leftMargin: 56; rightMargin: 66 }
          clip: true
          Row {
            id: dots
            x: Math.min((parent.width - width) / 2, parent.width - width); anchors.verticalCenter: parent.verticalCenter; spacing: 6
            Repeater {
              model: pass.length
              Cookie { required property int index; width: 20; height: 20; kind: ["cookie", "clover", "sunny", "burst", "circle"][index * 7 % 5]; color: [config.accent, config.third, config.fg][index % 3]; scale: 0; Component.onCompleted: scale = 1; Behavior on scale { NumberAnimation { duration: 240; easing.type: Easing.OutBack } } }
            }
          }
        }
        TextInput {
          id: pass
          width: 1; height: 1; opacity: 0; focus: true; activeFocusOnTab: true
          echoMode: TextInput.Password; readOnly: root.busy
          onTextEdited: { root.wrong = false; root.message = "" }
          onAccepted: root.submit()
          Keys.onEscapePressed: text = ""
        }
        Knob { anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } height: 48; solid: pass.length > 0; icon: "arrow_forward"; Accessible.name: "Log in"; onClicked: root.submit() }
      }
      T { anchors.horizontalCenter: parent.horizontalCenter; text: root.message || (keyboard.capsLock ? "Caps Lock is on" : ""); color: "#ffffff"; weight: Font.Medium }
    }

    Row {
      anchors { left: parent.left; bottom: parent.bottom; margins: 32 }
      spacing: 8
      Knob { id: desk; visible: root.sessions.length > 0; icon: "desktop_windows"; label: root.sessions[root.sessionIndex]?.name ?? ""; onClicked: picker.open ? picker.close() : picker.show() }
      Knob { visible: keyboard.layouts.length > 1; icon: "keyboard"; label: (keyboard.layouts[keyboard.currentLayout]?.shortName ?? "").toUpperCase(); onClicked: keyboard.currentLayout = (keyboard.currentLayout + 1) % keyboard.layouts.length }
      Knob { visible: root.users.length > 1; icon: "group"; label: "Switch user"; onClicked: { root.userIndex = (root.userIndex + 1) % root.users.length; pass.text = ""; root.message = ""; root.wrong = false; pass.forceActiveFocus() } }
    }
    Row {
      anchors { right: parent.right; bottom: parent.bottom; margins: 32 }
      spacing: 8
      Knob { visible: sddm.canSuspend; icon: "bedtime"; Accessible.name: "Sleep"; onClicked: sddm.suspend() }
      Knob { visible: sddm.canReboot; icon: "restart_alt"; Accessible.name: "Restart"; onClicked: sddm.reboot() }
      Knob { visible: sddm.canPowerOff; danger: true; icon: "power_settings_new"; Accessible.name: "Shut down"; onClicked: sddm.powerOff() }
    }
    // The desktops you can log in to, in a list above their button. Arrows and Enter work as well, Escape closes it.
    MouseArea { anchors.fill: parent; visible: picker.open; onClicked: picker.close() }
    Rectangle {
      id: picker
      property bool open: false
      property int at: 0
      property real wide: 0      // the longest name
      function show() { at = Math.max(0, root.sessionIndex); open = true; forceActiveFocus() }
      function close() { open = false; root.toField() }
      function pick(i) { root.sessionIndex = i; close() }
      onActiveFocusChanged: if (!activeFocus) open = false
      anchors { left: parent.left; leftMargin: 32; bottom: parent.bottom; bottomMargin: 32 + desk.height + 8 }
      width: Math.min(parent.width - 64, Math.max(240, desk.width, wide + 16)); height: Math.min(names.implicitHeight + 16, parent.height - 160)
      radius: 26; color: config.card
      visible: opacity > 0; enabled: open
      opacity: open ? 1 : 0; scale: open ? 1 : 0.92; transformOrigin: Item.BottomLeft
      Behavior on opacity { NumberAnimation { duration: 140 } }
      Behavior on scale { NumberAnimation { duration: 240; easing.type: Easing.OutBack } }
      Accessible.role: Accessible.List
      Accessible.name: "Desktop"
      Keys.onUpPressed: at = (at - 1 + root.sessions.length) % root.sessions.length
      Keys.onDownPressed: at = (at + 1) % root.sessions.length
      Keys.onReturnPressed: pick(at)
      Keys.onEnterPressed: pick(at)
      Keys.onSpacePressed: pick(at)
      Keys.onEscapePressed: close()
      onAtChanged: list.contentY = Math.max(0, Math.min(Math.max(at * 48 + 48 - list.height, Math.min(list.contentY, at * 48)), list.contentHeight - list.height))
      Flickable {
        id: list
        anchors { fill: parent; margins: 8 }
        contentHeight: names.implicitHeight; clip: true; boundsBehavior: Flickable.StopAtBounds
        Column {
          id: names
          width: list.width
          Repeater {
            model: root.sessions
            Rectangle {
              id: line
              required property var modelData
              required property int index
              readonly property bool chosen: index === root.sessionIndex
              readonly property color tone: chosen ? config.secondInk : config.fg
              width: list.width; height: 48; radius: 18
              color: chosen ? config.secondC : "transparent"
              Accessible.role: Accessible.ListItem
              Accessible.name: modelData.name
              Rectangle { anchors.fill: parent; radius: parent.radius; color: line.tone; opacity: press.pressed ? 0.12 : picker.at === line.index ? 0.08 : 0 }
              I { x: 14; anchors.verticalCenter: parent.verticalCenter; visible: line.chosen; text: "check"; color: line.tone }
              T { onImplicitWidthChanged: picker.wide = Math.max(picker.wide, implicitWidth + 66); anchors { left: parent.left; leftMargin: 48; right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter } text: line.modelData.name; color: line.tone; weight: line.chosen ? Font.DemiBold : Font.Medium }
              HoverHandler { cursorShape: Qt.PointingHandCursor; onHoveredChanged: if (hovered) picker.at = line.index }
              TapHandler { id: press; onTapped: picker.pick(line.index) }
            }
          }
        }
      }
    }
  }
  Component.onCompleted: if (root.mine) toField()
}
