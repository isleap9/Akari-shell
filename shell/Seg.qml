import QtQuick
// Connected button group. The chosen one turns into a pill. options: [[value, label, icon?], ...]
Row {
  id: root
  property var options: []
  property var value
  property int h: 40
  signal picked(var value)
  spacing: 3
  Repeater {
    model: root.options
    Rectangle {
      id: b
      required property var modelData
      required property int index
      readonly property bool here: modelData[0] === root.value
      readonly property color ink: here ? Theme.ink : Theme.secondInk
      readonly property real outer: height / 2
      readonly property real near: here || m.pressed ? outer : 8
      height: root.h; width: row.implicitWidth + (here ? 36 : 28)
      color: here ? Theme.accent : Theme.secondC
      topLeftRadius: index === 0 ? outer : near; bottomLeftRadius: topLeftRadius
      topRightRadius: index === root.options.length - 1 ? outer : near; bottomRightRadius: topRightRadius
      activeFocusOnTab: true
      border.width: activeFocus ? 2 : 0; border.color: Theme.fg
      Accessible.role: Accessible.RadioButton; Accessible.name: modelData[1]; Accessible.checked: here
      Keys.onSpacePressed: root.picked(modelData[0])
      Keys.onReturnPressed: root.picked(modelData[0])
      Behavior on width { Move { base: 300 } }
      Behavior on topLeftRadius { NumberAnimation { duration: Theme.ms(220); easing.type: Easing.OutCubic } }
      Behavior on topRightRadius { NumberAnimation { duration: Theme.ms(220); easing.type: Easing.OutCubic } }
      Behavior on color { ColorAnimation { duration: Theme.ms(180) } }
      Ripple { area: m; ink: b.ink; radius: b.here ? b.outer : Math.min(b.topLeftRadius, b.topRightRadius) }
      Row {
        id: row
        anchors.centerIn: parent; spacing: 6
        Icon { visible: b.here || !!b.modelData[2]; name: b.modelData[2] ?? "check"; on: b.here; size: 18; color: b.ink; anchors.verticalCenter: parent.verticalCenter }
        Txt { text: b.modelData[1]; step: -1; weight: b.here ? Font.Bold : Font.Medium; color: b.ink; anchors.verticalCenter: parent.verticalCenter }
      }
      MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.picked(b.modelData[0]) }
    }
  }
}
