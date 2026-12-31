import QtQuick
import QtQuick.Layouts
// A row with a text field.
SetRow {
  id: root
  property alias value: input.value
  property alias placeholder: input.hint
  signal edited(string text)
  air: 28
  Undo { row: root }
  SetInput { id: input; name: root.title; Layout.preferredWidth: 250; Layout.maximumWidth: root.width / 2 - 20; onAccepted: (t) => root.edited(t) }
}
