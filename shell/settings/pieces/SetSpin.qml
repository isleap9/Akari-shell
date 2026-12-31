import QtQuick
import qs.core
import qs.ui
// Minus, a number you can type, plus. Holding a button repeats, faster and faster.
Row {
  id: root
  property real value: 0
  property real from: 0
  property real to: 99
  property real step: 1
  property string unit
  readonly property int digits: step < 1 ? Math.max(1, Math.ceil(-Math.log10(step))) : 0
  property string name
  signal moved(real value)
  function put(v) { v = Number(Math.min(to, Math.max(from, v)).toFixed(digits)); if (v !== value) moved(v) }
  function nudge(n) { put(value + n * step) }
  spacing: 2
  component Side: Rectangle {
    id: side
    property bool plus: false
    readonly property alias down: sm.pressed
    enabled: plus ? root.value < root.to : root.value > root.from
    width: 32; height: 32; color: enabled ? Theme.ctl : Theme.tint(Theme.ctl, 0.4)
    property real near: sm.pressed ? 8 : 4
    topLeftRadius: plus ? near : 16; bottomLeftRadius: topLeftRadius; topRightRadius: plus ? 16 : near; bottomRightRadius: topRightRadius
    Behavior on near { Ease {} }
    Accessible.role: Accessible.Button; Accessible.name: (plus ? "More" : "Less") + (root.name ? ", " + root.name : ""); Accessible.onPressAction: root.nudge(plus ? 1 : -1)
    SetWave { area: sm }
    Icon { anchors.centerIn: parent; anchors.horizontalCenterOffset: sm.pressed ? 0 : side.plus ? -2 : 2; name: side.plus ? "add" : "remove"; size: 24; color: side.enabled ? Theme.dim : Theme.tint(Theme.fg, 0.38) }
    MouseArea { id: sm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onPressed: { root.nudge(side.plus ? 1 : -1); again.interval = 400; again.restart() } }
    Timer { id: again; running: false; repeat: true; onTriggered: { if (!sm.pressed) return stop(); root.nudge(side.plus ? 1 : -1); interval = Math.max(50, interval - 50) } }
  }
  Side {}
  Rectangle {
    width: Math.max(65, Math.ceil(field.implicitWidth) + 24); height: 32; radius: 4; color: Theme.ctl
    border.width: field.activeFocus ? 2 : 0; border.color: Theme.accent
    TextInput {
      id: field
      readonly property string plain: root.value.toFixed(root.digits)
      anchors.centerIn: parent
      text: plain + (activeFocus ? "" : root.unit)
      font.family: Theme.font; font.pixelSize: Math.round(12 * Theme.size / 11.25); color: Theme.fg; selectionColor: Theme.tint(Theme.accent, 0.4); selectedTextColor: Theme.fg
      renderType: Text.NativeRendering; selectByMouse: true; activeFocusOnTab: true; inputMethodHints: Qt.ImhFormattedNumbersOnly
      Accessible.role: Accessible.SpinBox; Accessible.name: root.name + ", " + plain + root.unit; Accessible.onIncreaseAction: root.nudge(1); Accessible.onDecreaseAction: root.nudge(-1)
      validator: RegularExpressionValidator { regularExpression: /-?[0-9]*[.,]?[0-9]*/ }
      function fresh() { text = Qt.binding(() => plain + (activeFocus ? "" : root.unit)) }
      function commit() { const v = parseFloat(text.replace(",", ".")); if (!isNaN(v)) root.put(v) }
      onActiveFocusChanged: { if (activeFocus) selectAll(); else fresh() }
      onTextEdited: typed = true
      property bool typed: false
      onEditingFinished: { if (typed) commit(); typed = false; fresh() }
      Keys.onUpPressed: { root.nudge(1); fresh() }
      Keys.onDownPressed: { root.nudge(-1); fresh() }
      Keys.onEscapePressed: (e) => { if (typed) { typed = false; fresh() } else e.accepted = false }
    }
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.NoButton; cursorShape: Qt.IBeamCursor }
  }
  Side { plus: true }
}
