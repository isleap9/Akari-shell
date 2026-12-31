import QtQuick
import qs.core
import qs.ui
// An outlined text field. It tells `accepted` on Return, when you leave it, and when the page closes; Escape puts the old text back.
Rectangle {
  id: root
  property string value
  property string hint
  property string name
  property string icon
  property bool secret: false
  property var valid: null             // a regular expression the text has to match, if any
  readonly property bool wrong: !!valid && input.text !== "" && !valid.test(input.text)
  property alias input: input
  readonly property alias text: input.text
  signal accepted(string text)
  signal returned()                    // Return, after `accepted`
  function clear() { input.text = "" }
  function commit() { if (input.text === value) return; if (wrong || (valid && !input.text)) input.text = value; else accepted(input.text) }
  onValueChanged: if (input.text !== value) input.text = value
  Component.onCompleted: input.text = value
  Component.onDestruction: if (!secret) commit()
  implicitWidth: 250; implicitHeight: 36; radius: Math.min(8, Theme.radius); color: "transparent"
  border.width: input.activeFocus ? 2 : 1; border.color: wrong ? Theme.bad : input.activeFocus ? Theme.accent : Theme.line
  Behavior on border.color { ColorAnimation { duration: Theme.ms(300) } }
  Rectangle { anchors.fill: parent; radius: parent.radius; color: Theme.fg; opacity: hov.hovered && !input.activeFocus ? 0.08 : 0; Behavior on opacity { Ease {} } }
  HoverHandler { id: hov; cursorShape: Qt.IBeamCursor }
  Icon { id: ic; visible: root.icon; name: root.icon; size: 20; color: Theme.dim; x: 12; anchors.verticalCenter: parent.verticalCenter }
  TextInput {
    id: input
    anchors { fill: parent; leftMargin: root.icon ? 40 : 16; rightMargin: 16 }
    verticalAlignment: TextInput.AlignVCenter; clip: true; selectByMouse: true; activeFocusOnTab: true
    color: Theme.fg; selectionColor: Theme.tint(Theme.accent, 0.4); selectedTextColor: Theme.fg
    font.family: Theme.font; font.pixelSize: Math.round(12 * Theme.size / 11.25); renderType: Text.NativeRendering
    echoMode: root.secret ? TextInput.Password : TextInput.Normal
    Accessible.role: Accessible.EditableText; Accessible.name: root.name || root.hint
    onEditingFinished: root.commit()
    onAccepted: root.returned()
    Keys.onEscapePressed: (e) => { if (text !== root.value) text = root.value; else e.accepted = false }
    Say { visible: !input.text; anchors.fill: parent; text: root.hint; color: Theme.dim }
  }
}
