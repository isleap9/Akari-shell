import QtQuick
import QtQuick.Layouts
import qs.core
import qs.services
import qs.settings.pieces
// Settings > Sound > Dictation: what it still needs, trying it out, and its shortcut.
ColumnLayout {
  id: root
  spacing: 2
  signal go(string id)
  readonly property bool listens: Dictate.dry && Dictate.phase === "listen"
  readonly property string flat: Dictate.keys.replace(/\s/g, "")
  readonly property bool clash: !!flat && Cfg.o.keys.some((b) => b.a !== "dictate" && b.k.replace(/\s/g, "") === flat)
  property bool tried: false
  Component.onCompleted: Dictate.look()
  // Leaving the page ends a try.
  Component.onDestruction: if (Dictate.dry) Dictate.cancel()
  function setKeys(text) {
    const k = text.toUpperCase().split(/[\s+]+/).filter((x) => x).join(" + "), rest = Cfg.o.keys.filter((b) => b.a !== "dictate")
    Cfg.set("keys", k ? rest.concat([{ k: k, a: "dictate" }]) : rest)
  }
  SetRow {
    visible: Dictate.known && !Dictate.programs
    first: true; icon: "extension"; title: "Get the programs"; hint: "'Dictation' in Akari Hello"
    SetTap { text: "Open Akari Hello"; onClicked: Sys.sh("qs -c akari ipc call shell hello get") }
  }
  SetRow {
    visible: Dictate.known && !Dictate.model
    first: Dictate.programs; icon: "download"; bad: !!Dictate.trouble && !Dictate.getting
    title: Dictate.checking ? "Checking the download…" : Dictate.getting ? "Downloading…  " + Math.round(Dictate.got * 100) + "%" : "Download the speech model"
    hint: Dictate.getting ? "574 MB, once. After this nothing goes online" : Dictate.trouble || "574 MB, once. Everything you say stays on this PC"
    SetTap { tone: Dictate.getting ? "tonal" : "filled"; text: Dictate.getting ? "Stop" : "Download"; onClicked: Dictate.getting ? Dictate.unfetch() : Dictate.fetch() }
  }
  SetRow {
    visible: Dictate.ready
    first: true; icon: root.listens ? "graphic_eq" : "mic"; tint: root.listens ? Theme.accent : Theme.dim; pt: 14
    bad: root.tried && !Dictate.busy && !!Dictate.note
    title: root.listens ? "Listening…" : Dictate.busy ? "Writing it down…" : "Try it"
    hint: root.listens ? "Press Stop when you are done" : root.tried && !Dictate.busy ? Dictate.note || Dictate.last : "Say something, and it is written here. Nothing leaves this PC"
    SetTap { tone: root.listens ? "filled" : "tonal"; icon: root.listens ? "stop" : "mic"; text: root.listens ? "Stop" : "Talk"; enabled: root.listens || !Dictate.busy; onClicked: if (enabled) { root.tried = true; Dictate.toggle(true) } }
  }
  SetText { title: "Shortcut"; value: Dictate.keys; placeholder: "SUPER + Z"; bad: root.clash; hint: bad ? "Used twice" : "Hold it while you talk, or press it to start and again to stop"; onEdited: (t) => root.setKeys(t) }
  SetLink { last: !Dictate.model; icon: "mic"; title: "Microphone"; hint: Sys.mic ? Sys.nodeName(Sys.mic) + (Sys.mic.audio?.muted ? ", muted" : "") : "None found"; onClicked: root.go("sound") }
  SetRow {
    visible: Dictate.model; last: true; icon: "delete"; title: "Remove the speech model"; hint: "Frees 574 MB on your disk"
    SetTap { tone: "text"; ink: Theme.bad; text: "Remove"; onClicked: Dictate.drop() }
  }
}
