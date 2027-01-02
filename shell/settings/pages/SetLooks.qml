import QtQuick
import QtQuick.Layouts
import qs.core
import qs.settings.pieces
// Settings > Colours & style > Saved looks.
ColumnLayout {
  id: root
  spacing: 2
  property string sure: ""
  Component.onCompleted: Presets.scan()
  SetRow {
    first: true; last: true; air: 28; icon: "add"
    title: "Save this look"; hint: "Everything but personal things"
    SetInput { id: nm; hint: "Name"; Layout.preferredWidth: Math.min(180, root.width / 3.5); onReturned: sv.clicked() }
    SetTap { id: sv; text: "Save"; enabled: Presets.clean(nm.text) !== ""; onClicked: { if (!enabled) return; Presets.save(nm.text); nm.clear() } }
  }
  SetHead { visible: Presets.names.length > 0; text: "Yours" }
  Repeater {
    model: Presets.names
    SetRow {
      required property string modelData
      required property int index
      first: index === 0; title: modelData; icon: "style"
      SetTap { tone: "text"; ink: Theme.bad; text: root.sure === modelData ? "Really delete" : "Delete"; label: text + " " + modelData; onClicked: { if (root.sure === modelData) Presets.drop(modelData); else root.sure = modelData } }
      SetTap { tone: "tonal"; toggle: true; text: "Use"; label: "Use " + modelData; onClicked: Presets.use(modelData) }
    }
  }
  SetLink { Layout.topMargin: Presets.names.length ? 0 : 14; first: !Presets.names.length; last: true; icon: "folder_open"; title: "Open the folder"; hint: "To share looks or add some"; onClicked: Sys.sh("xdg-open " + Sys.q(Presets.dir)) }
}
