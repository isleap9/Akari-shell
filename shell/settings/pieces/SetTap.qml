import QtQuick
import qs.ui
// A Pad the keyboard can reach. `label` is what screen readers say when there is only an icon.
Pad {
  id: root
  property string label
  pt: 12; activeFocusOnTab: true
  Accessible.name: label || text
  Accessible.onPressAction: clicked()
  Keys.onReturnPressed: clicked()
  Keys.onEnterPressed: clicked()
  Keys.onSpacePressed: clicked()
  SetFocus { out: 2 }
}
