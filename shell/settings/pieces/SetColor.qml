import QtQuick
import QtQuick.Layouts
import qs.ui
// A row with a few colours to press and a field for any other.
SetRow {
  id: root
  property string value
  signal picked(string value)
  air: 28
  Undo { row: root }
  Flow {
    Layout.preferredWidth: root.width > 560 ? 192 : 94; spacing: 5
    Repeater {
      model: ["#b3c7ec", "#a8d5a2", "#f0c17a", "#f29b9b", "#d3a9f0", "#7fd4d0"]
      Rectangle {
        id: dot
        required property string modelData
        readonly property bool here: root.value.toLowerCase() === modelData
        width: 27; height: 27; radius: here ? 9 : 13.5; color: modelData
        Behavior on radius { Ease {} }
        activeFocusOnTab: true
        Accessible.role: Accessible.RadioButton; Accessible.name: "Colour " + modelData; Accessible.checked: here; Accessible.onPressAction: root.picked(modelData)
        Keys.onReturnPressed: root.picked(modelData)
        Keys.onSpacePressed: root.picked(modelData)
        Icon { visible: dot.here; anchors.centerIn: parent; name: "check"; size: 18; color: "#1b1b1f" }
        SetFocus { out: 2 }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.picked(dot.modelData) }
      }
    }
  }
  SetInput { Layout.preferredWidth: 110; name: root.title + ", hex"; value: root.value; valid: /^#[0-9a-f]{6}$/i; input.maximumLength: 7; onAccepted: (t) => root.picked(t) }
}
