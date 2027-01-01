import QtQuick
import QtQuick.Layouts
import qs.core
import qs.settings.pieces
import qs.ui
// One look of the bar to pick, as a small screen.
Rectangle {
  id: sh
  required property var modelData
  readonly property string kind: modelData[0]
  readonly property bool here: Cfg.barLook === kind
  readonly property bool eyed: sm.containsMouse || activeFocus
  signal peek(string look, bool on)      // pointed at, so the large one can show it
  onEyedChanged: peek(kind, eyed)
  function pick() { Cfg.wear(kind) }
  Layout.fillWidth: true; implicitHeight: pic.height + 40; radius: sm.pressed ? 12 : here ? Theme.radius : Math.min(20, Theme.radius)
  color: here ? Theme.secondC : Theme.card
  Behavior on radius { Ease {} }
  Behavior on color { ColorAnimation { duration: Theme.ms(300) } }
  activeFocusOnTab: true
  Accessible.role: Accessible.RadioButton; Accessible.name: modelData[1] + " bar"; Accessible.checked: here; Accessible.onPressAction: pick()
  Keys.onReturnPressed: pick()
  Keys.onSpacePressed: pick()
  SetWave { area: sm }
  SetFocus {}
  SetStage { id: pic; x: 8; y: 8; width: parent.width - 16; height: Math.round(width * 0.42); radius: Math.min(10, Theme.radius); look: sh.kind }
  Say { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 9 } text: sh.modelData[1]; weight: Font.Medium; color: sh.here ? Theme.secondInk : Theme.fg }
  MouseArea { id: sm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: sh.pick() }
}
