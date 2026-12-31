import QtQuick
import qs.core
import qs.ui
// What the chat offers after a "/": commands, and for some of them a list to choose from (`/model `, `/history `).
Rectangle {
  id: root
  required property var talk
  property string text                     // what is in the message field
  property bool shut: false                // Esc closes it until the text changes
  signal fill(string text)                 // puts this in the field instead
  signal attach(string how)
  signal usage()
  signal leave()                           // the command goes somewhere else
  readonly property bool agent: Ai.who !== "server"
  readonly property bool claude: Ai.who === "claude"
  readonly property bool mayChange: agent && Cfg.o.ai.may === "akari"
  readonly property bool some: talk.rows.count > 0
  readonly property var parts: /^\/(\S*)(?: ([^\n]*))?$/.exec(text)
  readonly property string sub: parts && parts[2] !== undefined && ["model", "effort", "history"].includes(parts[1]) ? parts[1] : ""
  readonly property string find: (sub ? parts[2] : parts?.[1] ?? "").toLowerCase().trim()

  // [name, icon, what it does, shown, action or nothing when a list or more text follows]
  readonly property var commands: [
    ["new", "edit_square", "Start a new chat", some, () => talk.clear()],
    ["history", "history", "Open an earlier chat", agent, null],
    ["model", "neurology", "Choose the model", true, null],
    ["effort", "psychology", "How long it thinks", agent, null],
    ["screen", "screenshot_region", "Show it a part of your screen", agent, () => attach("screen")],
    ["picture", "image", "Add a picture from a file", agent, () => attach("file")],
    ["paste", "content_paste", "Add the picture you copied", agent, () => attach("clip")],
    ["akari-theme", "palette", "Make a colour theme", mayChange, null],
    ["akari-bar", "toolbar", "Draw a new bar", mayChange, null],
    ["akari-look", "style", "Make a whole look", mayChange, null],
    ["akari", "tune", "Change or fix something on this desktop", mayChange, null],
    ["retry", "refresh", "Ask your last question again", some && !talk.busy, () => talk.retry()],
    ["copy", "content_copy", "Copy the last answer", some, () => Ai.copy(talk.last("assistant"))],
    ["compact", "compress", "Summarise this chat to make room", agent && talk.session !== "" && !talk.busy, () => talk.compact()],
    ["context", "donut_small", "How full this chat is", claude && !talk.busy, () => talk.ask("/context")],
    ["usage", "data_usage", "How much of your plans is used", agent, () => usage()],
    [mayChange ? "talk-only" : "allow-changes", mayChange ? "lock" : "lock_open", mayChange ? "Stop it from changing this desktop" : "Let it change this desktop", agent, () => Cfg.set("ai.may", mayChange ? "talk" : "akari")],
    ["claude", "swap_horiz", "Talk to Claude Code", !claude, () => Cfg.set("ai.chat", "claude")],
    ["opencode", "swap_horiz", "Talk to OpenCode", Ai.who !== "opencode", () => Cfg.set("ai.chat", "opencode")],
    ["ollama", "swap_horiz", "Talk to your model server", agent, () => Cfg.set("ai.chat", "server")],
    ["terminal", "terminal", "Continue in a terminal", agent && talk.session !== "" && !talk.busy, () => { Ai.terminal(); leave() }],
    ["settings", "settings", "Open the AI settings", true, () => { leave(); Sys.sh("qs -c akari ipc call shell page ai.chat") }]
  ]
  // { icon, name, about, on, go }
  readonly property var items: {
    if (!parts || shut) return []
    const has = (...t) => find.split(/\s+/).every((w) => t.join(" ").toLowerCase().includes(w))
    if (sub === "model") return [{ icon: "auto_awesome", name: "Default", about: "Whatever " + (agent ? "it is set to" : "the settings say"), on: !talk.model, go: () => Ai.setModel("") }].filter((x) => has(x.name))
      .concat(Ai.models.filter((x) => has(x.name, x.id)).map((x) => ({ icon: "neurology", name: x.name, about: x.from, on: talk.model === x.id, go: () => Ai.setModel(x.id) })))
    if (sub === "effort") return [{ icon: "psychology", name: "Default", about: "", on: !talk.effort, go: () => Ai.setEffort("") }].concat(Ai.efforts.map((x) => ({ icon: "psychology", name: x, about: "", on: talk.effort === x, go: () => Ai.setEffort(x) }))).filter((x) => has(x.name))
    if (sub === "history") return Ai.chats.filter((x) => has(x.title)).map((x) => ({ icon: "chat_bubble", name: x.title, about: Qt.formatDateTime(new Date(x.at), "d MMM HH:mm"), on: talk.session === x.id, go: () => talk.open(x.id) }))
    if (parts[2] !== undefined) return []
    const all = commands.filter((c) => c[3]), first = all.filter((c) => c[0].startsWith(find)), rest = all.filter((c) => !c[0].startsWith(find) && has(c[0], c[2]))
    return first.concat(rest).map((c) => ({ icon: c[1], name: "/" + c[0], about: c[2], on: false, go: c[4], next: c[4] ? "" : "/" + c[0] + " " }))
  }
  readonly property bool open: items.length > 0 || sub !== "" && !shut
  readonly property int most: 7
  onTextChanged: { shut = false; list.currentIndex = 0 }
  onSubChanged: { if (sub === "history") Ai.loadChats(); else if (sub) Ai.loadModels() }
  function use(i) { const x = items[i]; if (!x) return; if (x.next) fill(x.next); else { fill(""); x.go() } }
  // The keys the field passes on. True when the menu used it.
  function key(e) {
    if (!open) return false
    if (e.key === Qt.Key_Escape) shut = true
    else if (e.key === Qt.Key_Down) list.currentIndex = (list.currentIndex + 1) % Math.max(1, items.length)
    else if (e.key === Qt.Key_Up) list.currentIndex = (list.currentIndex - 1 + items.length) % Math.max(1, items.length)
    else if (e.key === Qt.Key_Tab || (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) && !(e.modifiers & Qt.ShiftModifier)) use(list.currentIndex)
    else return false
    return true
  }

  height: Math.min(most, Math.max(1, items.length)) * 44 + 12; radius: 20; color: Theme.mix(Theme.bg, Theme.ctl, 0.7)
  visible: opacity > 0; opacity: open ? 1 : 0
  Behavior on opacity { NumberAnimation { duration: Theme.ms(120) } }
  Say { visible: !root.items.length; anchors.verticalCenter: parent.verticalCenter; x: 22; color: Theme.dim; text: Ai.loading ? "Looking…" : root.sub === "history" ? "No earlier chats" : root.sub === "effort" ? "This model has no levels" : "Nothing found" }
  ListView {
    id: list
    anchors { fill: parent; margins: 6 }
    clip: true; boundsBehavior: Flickable.StopAtBounds; model: root.items
    highlightMoveDuration: 0
    delegate: Rectangle {
      id: it
      required property var modelData
      required property int index
      width: ListView.view.width; height: 44; radius: 14
      color: ListView.isCurrentItem ? Theme.secondC : "transparent"
      readonly property color ink: ListView.isCurrentItem ? Theme.secondInk : Theme.fg
      Icon { x: 14; anchors.verticalCenter: parent.verticalCenter; name: it.modelData.icon; size: 20; color: it.ink }
      Say { id: nm; x: 46; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, it.width - 60 - (ab.text ? Math.min(ab.implicitWidth, 260) + 16 : 0) - (it.modelData.on ? 28 : 0)); text: it.modelData.name; textFormat: Text.PlainText; color: it.ink }
      Say { id: ab; anchors { right: parent.right; rightMargin: it.modelData.on ? 42 : 14; verticalCenter: parent.verticalCenter } text: it.modelData.about; pt: 11; color: it.ink; opacity: 0.7 }
      Icon { visible: it.modelData.on; anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } name: "check"; size: 20; color: it.ink }
      MouseArea { anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onPositionChanged: list.currentIndex = it.index; onClicked: root.use(it.index) }
    }
  }
}
