import QtQuick
import QtQuick.Layouts
import qs.core
import qs.services
import qs.settings.pieces
// Settings > Updates: what is waiting, from Arch, the AUR and Akari itself.
ColumnLayout {
  id: root
  spacing: 2
  readonly property int most: 12
  property bool all: false
  readonly property bool on: Cfg.o.updates.on
  SetRow {
    first: true; icon: Updates.count ? "deployed_code_update" : "check_circle"; tint: Theme.accent; pt: 14
    title: Updates.busy ? "Looking for updates…" : !root.on ? "Not looking for updates" : Updates.count ? Updates.count + (Updates.count === 1 ? " update" : " updates") + " waiting" : "Up to date"
    hint: "From Arch, the AUR and Akari itself"
    SetTap { tone: "tonal"; text: "Check now"; enabled: root.on && !Updates.busy; onClicked: if (enabled) Updates.check() }
    SetTap { visible: Updates.count > 0; text: "Install"; onClicked: Updates.install() }
  }
  SetEmpty { visible: !Updates.count; last: true; icon: "package_2"; text: Updates.busy ? "One moment" : "Nothing to install" }
  Repeater {
    model: root.all ? Updates.list : Updates.list.slice(0, root.most)
    SetInfo { required property string modelData; required property int index; readonly property var w: modelData.trim().split(/\s+/); last: index === Updates.count - 1; title: w[0]; value: w.slice(1).join(" ").replace("->", "→") }
  }
  SetLink { visible: Updates.count > root.most && !root.all; last: true; icon: "expand_content"; title: "Show all " + Updates.count; onClicked: root.all = true }
}
