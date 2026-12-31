import QtQuick
import qs.core
import qs.ui
// A result's number while Alt is held in the launcher.
Rectangle {
  id: root
  property int n: 1
  width: 20; height: 20; radius: 10
  color: Theme.primaryC
  Txt { anchors.centerIn: parent; text: String(root.n); step: -3; weight: Font.Bold; color: Theme.primaryInk }
}
