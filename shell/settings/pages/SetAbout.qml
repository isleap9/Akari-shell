import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.core
import qs.settings.pieces
import qs.ui
// Settings > About: this PC, what the shell runs on, and your settings file.
ColumnLayout {
  id: root
  spacing: 2
  property var facts: ({})
  property string note: ""
  property bool sure: false
  property bool busy: false
  property bool trouble: false
  property string report: ""
  Process {
    id: doc
    command: [Sys.tool, "doctor"]
    stdout: StdioCollector { onStreamFinished: root.report = text.trim() }
    stderr: StdioCollector { onStreamFinished: if (!root.report) root.report = text.trim() }
    onExited: (code) => { root.busy = false; root.trouble = code !== 0 }
  }
  Process {
    running: true
    command: ["sh", "-c", `. /etc/os-release; echo "Name|$(cat /etc/hostname 2>/dev/null || uname -n)"; echo "System|$PRETTY_NAME"; echo "Kernel|$(uname -r)"; echo "Processor|$(sed -n 's/^model name.*: //p' /proc/cpuinfo | head -1)"; echo "Graphics|$(lspci 2>/dev/null | sed -n 's/.*\\(VGA\\|3D\\).*: //p' | paste -sd, | sed 's/,/, /g')"; echo "Memory|$(awk '/MemTotal/{printf "%.0f GB", $2/1048576}' /proc/meminfo)"; echo "Storage|$(df -h / | awk 'NR==2{print $4 " free of " $2}')"; echo "Up for|$(uptime -p | sed 's/^up //')"; echo "Hyprland|$(hyprctl version 2>/dev/null | head -1 | cut -d' ' -f2)"; echo "Quickshell|$(qs --version 2>/dev/null | sed -n 's/^[Qq]uickshell \\([0-9.]*\\).*/\\1/p' | head -1)"; echo "Qt|$(qmake6 -query QT_VERSION 2>/dev/null)"; echo "Shell|$(git -C "$1" log -1 --format='%h, %cs' 2>/dev/null)"`, "sh", Quickshell.shellDir]
    stdout: StdioCollector { onStreamFinished: { const o = {}; for (const l of text.trim().split("\n")) { const i = l.indexOf("|"); if (l.slice(i + 1)) o[l.slice(0, i)] = l.slice(i + 1) } root.facts = o } }
  }
  component Facts: Repeater {
    id: fs
    property var names: []
    readonly property var there: names.filter((n) => root.facts[n])
    model: there
    SetInfo { required property string modelData; required property int index; first: index === 0; last: index === fs.there.length - 1; title: modelData; value: root.facts[modelData] }
  }
  SetBox {
    first: true; last: true; label: "Akari"
    implicitHeight: hero.implicitHeight + 56
    ColumnLayout {
      id: hero
      anchors.centerIn: parent; spacing: 8
      // It opens out once, and again when you press it.
      Item {
        Layout.alignment: Qt.AlignHCenter; implicitWidth: 168; implicitHeight: 168
        Form { id: gem; anchors.fill: parent; size: 168; kind: "gem"; color: Theme.primaryC; Move { id: spin; target: gem; property: "turn"; from: -90; to: 0; base: 900; running: true } }
        ArchLogo { id: mark; anchors.centerIn: parent; size: 92; color: Theme.primaryInk; Move { id: grow; target: mark; property: "scale"; from: 0.5; to: 1; base: 700; running: true } }
        TapHandler { onTapped: { spin.restart(); grow.restart() } }
      }
      Say { Layout.alignment: Qt.AlignHCenter; Layout.topMargin: 8; text: "Akari"; pt: 32; weight: Font.Medium }
      Say { Layout.alignment: Qt.AlignHCenter; text: root.facts["Shell"] ?? " "; pt: 14; color: Theme.dim }
    }
  }
  SetHead { text: "System" }
  Facts { names: ["Name", "System", "Kernel", "Processor", "Graphics", "Memory", "Storage", "Up for"] }
  SetHead { text: "Software" }
  Facts { names: ["Shell", "Hyprland", "Quickshell", "Qt"] }
  SetHead { text: "Health" }
  SetRow {
    first: true; last: !root.report; icon: "troubleshoot"; bad: root.trouble
    title: root.busy ? "Checking…" : "Doctor"
    hint: root.busy ? "Looking at programs, links, settings and the log"
      : !root.report ? "Checks programs, Hyprland, links, settings, the log and the login screen"
      : root.trouble ? "Problems found. See below." : "No problems found."
    SetTap { tone: "tonal"; text: root.busy ? "Checking…" : root.report ? "Check again" : "Run"; enabled: !root.busy; onClicked: { root.report = ""; root.trouble = false; root.busy = true; doc.running = true } }
  }
  SetBox {
    visible: !!root.report; last: true; label: "Doctor results"
    implicitHeight: out.implicitHeight + 40
    Say { id: out; anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: 20; rightMargin: 20; topMargin: 16 } wrapMode: Text.Wrap; pt: 11; color: root.trouble ? Theme.bad : Theme.dim; text: root.report }
  }
  SetHead { text: "Akari Hello" }
  SetLink { first: true; last: true; icon: "waving_hand"; title: "Open Akari Hello"; hint: "Optional apps and tools, shortcuts and help"; onClicked: Sys.sh("qs -c akari ipc call shell hello welcome") }
  SetHead { text: "Your settings" }
  SetRow { first: true; icon: "save"; title: "Back up"; hint: root.note || "Saves a copy next to settings.json"; SetTap { tone: "tonal"; text: "Back up"; onClicked: { Sys.sh("cp " + Sys.q(Cfg.dir + "/settings.json") + " " + Sys.q(Cfg.dir + "/settings-") + "$(date +%F-%H%M%S).json"); root.note = "Saved in ~/.config/akari" } } }
  SetRow { icon: "edit_document"; title: "Edit by hand"; hint: "Changes show up when you save"; SetTap { tone: "tonal"; text: "Open file"; onClicked: Sys.sh("xdg-open " + Sys.q(Cfg.dir + "/settings.json")) } }
  SetRow {
    last: true; icon: "restart_alt"; title: "Reset everything"; bad: root.sure; hint: root.sure ? "This can't be undone" : "Puts every setting back to how it came"
    SetTap { visible: root.sure; tone: "text"; text: "Cancel"; onClicked: root.sure = false }
    SetTap { fill: Theme.badC; ink: Theme.badInk; text: root.sure ? "Yes, reset" : "Reset"; onClicked: { if (root.sure) Cfg.reset(); root.sure = !root.sure } }
  }
}
