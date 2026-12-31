import QtQuick
import qs.ui
// A row that is one big switch.
SetRow {
  id: root
  property bool on: false
  signal toggled()
  tap: true; onClicked: toggled()
  Accessible.role: Accessible.CheckBox; Accessible.checked: on; Accessible.onToggleAction: toggled()
  Undo { row: root }
  Flip { on: root.on; held: root.pressed; Accessible.ignored: true; onToggled: root.toggled() }
}
