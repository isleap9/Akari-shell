import QtQuick
import QtQuick.Layouts
import qs.core
import qs.ui
// The chat: Claude Code, OpenCode or a model server, each with a conversation of its own. A tab of the dashboard, and a panel by
// itself when that tab is off.
Item {
  id: root
  required property var bar
  property bool tab: false
  readonly property var talk: Ai.talk
  readonly property bool agent: Ai.who !== "server"
  implicitWidth: tab ? 760 : 540; implicitHeight: tab ? Math.min(520, bar.screen.height - 220) : 640
  Component.onCompleted: { AiUsage.fresh(120); Ai.look(); put(talk.draft) }
  // Every assistant keeps its own unsent message.
  onTalkChanged: put(talk.draft)
  function put(t) { input.text = t; input.cursorPosition = input.length; input.forceActiveFocus() }
  function attach(how) { Ai.attach(how); if (how !== "clip") bar.close() }
  // The questions you asked before, with Up and Down in the field.
  property int past: -1
  function recall(step) {
    const all = []
    for (let i = talk.rows.count - 1; i >= 0; i--) if (talk.rows.get(i).who === "user") all.push(talk.rows.get(i).text)
    if (!all.length) return
    const n = Math.max(-1, Math.min(all.length - 1, past + step))
    put(n < 0 ? "" : all[n]); past = n
  }
  function send() { if (talk.busy || Ai.missing || !input.text.trim()) return; talk.ask(input.text); put(""); list.stick = true }
  // Pictures would be fetched from the web as soon as an answer names one, so they stay links.
  function safe(t) { return t.replace(/!\[/g, "[").replace(/<(?=[a-z\/!])/gi, "<\u200b") }

  // A dashboard opened by pointing has no keyboard and leaves with the pointer. A click in here makes it stay (`deep`). It lies on top
  // because the text field and the buttons keep clicks to themselves, and is a PointHandler because a TapHandler would take them.
  Item { z: 10; anchors.fill: parent; PointHandler { onActiveChanged: if (active && root.tab) root.bar.deep = true } }
  Connections { target: root.bar; function onDeepChanged() { if (root.bar.deep) input.forceActiveFocus() } }

  ColumnLayout {
    anchors { fill: parent; margins: root.tab ? 0 : 16 }
    spacing: 12
    RowLayout {
      spacing: 4
      Repeater {
        model: Ai.kinds
        Pad {
          required property var modelData
          toggle: true; on: Ai.who === modelData[0]; text: modelData[1]; implicitHeight: 36
          onClicked: { Cfg.set("ai.chat", modelData[0]); input.forceActiveFocus() }
        }
      }
      Item { Layout.fillWidth: true }
      Pad {
        readonly property var plan: AiUsage.list.find((p) => p.id === Ai.who) ?? null
        visible: !!plan; tone: "text"; implicitHeight: 36; text: plan ? Math.round(plan.top.used) + "% of " + plan.top.name.toLowerCase() : ""; ink: plan && plan.top.used >= 75 ? AiUsage.ink(plan.top.used) : Theme.dim
        Accessible.name: "Plan usage"; onClicked: root.bar.open("usage", null)
      }
      Pad { visible: root.agent; tone: "text"; icon: "terminal"; size: 20; enabled: root.talk.session !== "" && !root.talk.busy; Accessible.name: "Continue in a terminal"; onClicked: { Ai.terminal(); root.bar.close() } }
      Pad { tone: "text"; icon: "settings"; size: 20; Accessible.name: "Settings"; onClicked: { root.bar.close(); Sys.sh("qs -c akari ipc call shell page ai.chat") } }
      Pad { tone: "text"; icon: "edit_square"; size: 20; enabled: root.talk.rows.count > 0; Accessible.name: "New chat"; onClicked: { root.talk.clear(); input.forceActiveFocus() } }
    }
    ListView {
      id: list
      property bool stick: true        // follows the answer until you scroll up
      Layout.fillWidth: true; Layout.fillHeight: true; clip: true; spacing: 12; boundsBehavior: Flickable.StopAtBounds
      model: root.talk.rows
      onModelChanged: { stick = true; Qt.callLater(positionViewAtEnd) }
      onMovementEnded: stick = atYEnd
      onContentHeightChanged: if (stick) Qt.callLater(positionViewAtEnd)
      delegate: Item {
        id: m
        required property int index
        required property string who
        required property string text
        required property string steps
        required property string note
        required property string pics
        readonly property bool me: who === "user"
        readonly property bool waits: !me && root.talk.busy && index === list.count - 1
        width: ListView.view.width; height: col.height
        HoverHandler { id: mh }
        Rectangle { visible: m.me; anchors.fill: col; radius: 20; bottomRightRadius: 6; color: Theme.secondC }
        Column {
          id: col
          anchors.right: m.me ? parent.right : undefined
          width: m.me ? Math.min(m.width * 0.82, Math.max(words.implicitWidth, m.pics ? m.pics.split("\n").length * 64 - 8 : 0) + 32) : m.width
          topPadding: m.me ? 10 : 0; bottomPadding: topPadding; spacing: 8
          ChatPics { visible: m.pics !== ""; x: 16; pics: m.pics ? m.pics.split("\n") : [] }
          Column {
            visible: m.steps !== ""; width: parent.width; spacing: 4
            Repeater {
              model: m.steps ? m.steps.split("\n") : []
              Row {
                required property string modelData
                spacing: 8
                Icon { name: "subdirectory_arrow_right"; size: 16; color: Theme.line; anchors.verticalCenter: parent.verticalCenter }
                Say { text: parent.modelData; width: Math.min(implicitWidth, m.width - 24); pt: 10; family: Cfg.o.fonts.mono; color: Theme.dim }
              }
            }
          }
          TextEdit {
            id: words
            visible: m.text !== ""
            x: m.me ? 16 : 0; width: m.me ? m.width * 0.82 - 32 : m.width
            readOnly: true; selectByMouse: true; wrapMode: TextEdit.Wrap; textFormat: m.me ? TextEdit.PlainText : TextEdit.MarkdownText
            text: m.me ? m.text : root.safe(m.text)
            color: m.me ? Theme.secondInk : Theme.fg; selectionColor: Theme.accent; selectedTextColor: Theme.ink; palette.link: Theme.accent
            font.family: Theme.font; font.pixelSize: Math.round(12 * Theme.size / 11.25)
            onLinkActivated: (l) => { if (/^https?:\/\//.test(l)) { Sys.sh("xdg-open " + Sys.q(l)); root.bar.close() } }
            HoverHandler { enabled: words.hoveredLink !== ""; cursorShape: Qt.PointingHandCursor }
          }
          Say { visible: m.waits; text: m.steps || m.text ? "Working…" : "Thinking…"; color: Theme.line }
          Say { visible: m.note !== ""; width: m.width; wrapMode: Text.Wrap; text: m.note; pt: 11; color: Theme.line; textFormat: Text.PlainText }
          Row {
            visible: !m.me && !m.waits && m.text !== ""; spacing: 2; x: -6
            opacity: mh.hovered || m.index === list.count - 1 ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.ms(150) } }
            Pad { id: cp; property bool done: false; tone: "text"; icon: done ? "check" : "content_copy"; size: 16; pad: 6; Accessible.name: "Copy"; onClicked: { Ai.copy(m.text); done = true; undone.restart() } Timer { id: undone; interval: 1500; onTriggered: cp.done = false } }
            Pad { visible: m.index === list.count - 1; tone: "text"; icon: "refresh"; size: 16; pad: 6; Accessible.name: "Ask again"; onClicked: root.talk.retry() }
          }
        }
      }
      ColumnLayout {
        visible: !root.talk.rows.count
        anchors.centerIn: parent; width: parent.width; spacing: 8
        MShape { Layout.alignment: Qt.AlignHCenter; size: 72; color: Theme.primaryC; Icon { anchors.centerIn: parent; name: "auto_awesome"; on: true; size: 32; color: Theme.primaryInk } }
        Say { Layout.fillWidth: true; Layout.topMargin: 8; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; pt: 16; text: Ai.missing ? "Install " + (Ai.who === "claude" ? "Claude Code" : "OpenCode") + " to use this" : "What can I do for you?" }
        Say { Layout.fillWidth: true; Layout.bottomMargin: 8; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; color: Theme.dim; text: !root.agent ? Cfg.o.ai.model + ", which can only talk" : Cfg.o.ai.may === "akari" ? "It can also change this desktop" : "It can talk and search the web" }
        Repeater {
          model: root.agent && Cfg.o.ai.may === "akari" && !Ai.missing ? ["Make a theme that fits my wallpaper", "/akari-bar ", "Which shortcuts do I have?"] : []
          Pad { required property string modelData; Layout.alignment: Qt.AlignHCenter; tone: "tonal"; text: modelData === "/akari-bar " ? "Make me a new bar…" : modelData; implicitHeight: 36; onClicked: root.put(modelData) }
        }
      }
    }
    Rectangle {
      id: box
      Layout.fillWidth: true; implicitHeight: inside.implicitHeight + 20; radius: 26; color: Theme.ctl
      ColumnLayout {
        id: inside
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 8; bottomMargin: 8 }
        spacing: 6
        ChatPics { visible: root.talk.pics.length > 0; Layout.leftMargin: 10; Layout.topMargin: 4; edits: true; pics: root.talk.pics; onRemoved: (i) => root.talk.pics = root.talk.pics.filter((_, k) => k !== i) }
        Flickable {
          id: fl
          Layout.fillWidth: true; Layout.leftMargin: 12; Layout.rightMargin: 12; Layout.topMargin: 2
          implicitHeight: Math.min(120, Math.max(22, input.implicitHeight))
          clip: true; contentHeight: input.implicitHeight; boundsBehavior: Flickable.StopAtBounds
          TextEdit {
            id: input
            width: fl.width; height: Math.max(implicitHeight, fl.height); wrapMode: TextEdit.Wrap; textFormat: TextEdit.PlainText; selectByMouse: true
            color: Theme.fg; selectionColor: Theme.accent; selectedTextColor: Theme.ink
            font.family: Theme.font; font.pixelSize: Math.round(12 * Theme.size / 11.25)
            onTextChanged: { root.talk.draft = text; root.past = -1 }
            onCursorRectangleChanged: { const r = cursorRectangle; if (r.y < fl.contentY) fl.contentY = r.y; else if (r.y + r.height > fl.contentY + fl.height) fl.contentY = r.y + r.height - fl.height }
            Keys.onPressed: (e) => {
              const enter = e.key === Qt.Key_Return || e.key === Qt.Key_Enter
              if (menu.key(e)) e.accepted = true
              else if (enter && !(e.modifiers & Qt.ShiftModifier)) { root.send(); e.accepted = true }
              else if (e.key === Qt.Key_Escape) { root.bar.close(); e.accepted = true }
              else if (e.key === Qt.Key_Up && (!text || root.past >= 0)) { root.recall(1); e.accepted = true }
              else if (e.key === Qt.Key_Down && root.past >= 0) { root.recall(-1); e.accepted = true }
              else if (root.agent && e.matches(StandardKey.Paste)) { root.attach("clip"); e.accepted = true }      // no picture there: noPicture pastes the text
            }
            Say { visible: !input.text; text: "Message " + (Ai.kinds.find((k) => k[0] === Ai.who)?.[1] ?? "") + ", or / for commands"; color: Theme.dim }
          }
        }
        RowLayout {
          spacing: 2
          Pad { tone: "text"; text: "/"; pt: 14; implicitWidth: 36; implicitHeight: 36; Accessible.name: "Commands"; onClicked: root.put("/") }
          Pad { visible: root.agent; tone: "text"; icon: "image"; size: 20; Accessible.name: "Add a picture"; onClicked: root.attach("file") }
          Pad { visible: root.agent; tone: "text"; icon: "screenshot_region"; size: 20; Accessible.name: "Show a part of the screen"; onClicked: root.attach("screen") }
          Pad { visible: root.agent; tone: "text"; icon: "history"; size: 20; Accessible.name: "Earlier chats"; onClicked: root.put("/history ") }
          Item { Layout.fillWidth: true }
          Pad { tone: "text"; text: root.talk.model ? Ai.nice(root.talk.model) : root.talk.used ? Ai.nice(root.talk.used) : "Default model"; implicitHeight: 36; Accessible.name: "Model"; onClicked: root.put("/model ") }
          Pad { visible: root.agent; tone: "text"; text: root.talk.effort || "effort"; implicitHeight: 36; Accessible.name: "Effort"; onClicked: root.put("/effort ") }
          Pad { icon: root.talk.busy ? "stop" : "arrow_upward"; size: 22; pad: 7; enabled: root.talk.busy || input.text.trim() !== "" && !Ai.missing; Accessible.name: root.talk.busy ? "Stop" : "Send"; onClicked: root.talk.busy ? root.talk.stop() : root.send() }
        }
      }
    }
  }
  Connections { target: Ai; function onNoPicture() { if (!Ai.back) input.paste() } }
  ChatMenu {
    id: menu
    z: 5; talk: root.talk; text: input.text
    anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: root.tab ? 0 : 16; bottomMargin: box.height + (root.tab ? 0 : 16) + 8 }
    onFill: (t) => root.put(t)
    onAttach: (how) => root.attach(how)
    onLeave: root.bar.close()
    onUsage: root.bar.open("usage", null)
  }
}
