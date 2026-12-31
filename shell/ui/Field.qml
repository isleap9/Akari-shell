import QtQuick
import qs.core
Rectangle {
  id: root
  property alias text: input.text
  property alias input: input
  property string hint
  property string icon
  property bool secret: false
  signal edited(string text)       // every keystroke
  signal accepted(string text)     // Return, or leaving the field
  implicitHeight: 40; implicitWidth: 260
  radius: height / 2
  color: Theme.ctl
  border.width: input.activeFocus ? 2 : 0; border.color: Theme.accent
  Icon { id: ic; visible: root.icon; name: root.icon; size: 20; color: Theme.dim; x: 14; anchors.verticalCenter: parent.verticalCenter }
  TextInput {
    id: input
    anchors { fill: parent; leftMargin: root.icon ? 44 : 18; rightMargin: 18 }
    verticalAlignment: TextInput.AlignVCenter
    color: Theme.fg; selectionColor: Theme.accent; selectedTextColor: Theme.ink
    font.family: Theme.font; font.pixelSize: Theme.size - 1
    clip: true; selectByMouse: true; activeFocusOnTab: true
    echoMode: root.secret ? TextInput.Password : TextInput.Normal
    onTextEdited: root.edited(text)
    onEditingFinished: root.accepted(text)
    Txt { visible: !input.text; text: root.hint; color: Theme.dim; step: -1; anchors.fill: parent }
  }
}
