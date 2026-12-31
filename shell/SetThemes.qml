import QtQuick
import QtQuick.Layouts
import "Schema.js" as Schema
// Settings > Colours: the theme picker. Every card is drawn in its own colours.
GridLayout {
  id: root
  columns: width > 560 ? 3 : 2; columnSpacing: 8; rowSpacing: 8; uniformCellWidths: true
  Repeater {
    model: [["wallpaper", "From wallpaper"], ["accent", "Accent"]].concat(Object.keys(Schema.THEMES).map((k) => [k, Schema.THEMES[k][0]]))
    Rectangle {
      id: th
      required property var modelData
      readonly property bool here: Cfg.o.theme.source === modelData[0]
      readonly property var p: Schema.THEMES[modelData[0]]?.slice(2) ?? (here ? Theme.p : Theme.generate(modelData[0] === "accent" ? Theme.toLch(Qt.color(Cfg.o.theme.accent)) : { l: 0.7, c: 0.06, h: -1.7 }, Cfg.o.theme.mode !== "light", Cfg.o.theme.tone))
      function pick() { Cfg.set("theme.source", modelData[0]) }
      Layout.fillWidth: true; implicitHeight: 96
      radius: tm.pressed ? 12 : here ? Theme.radius : Math.min(20, Theme.radius); color: p[0]
      border.width: here ? 3 : 1; border.color: here ? Theme.accent : Theme.faint
      Behavior on radius { Ease {} }
      activeFocusOnTab: true
      Accessible.role: Accessible.RadioButton; Accessible.name: modelData[1] + " theme"; Accessible.checked: here; Accessible.onPressAction: pick()
      Keys.onReturnPressed: pick()
      Keys.onSpacePressed: pick()
      SetWave { area: tm; ink: th.p[4] }
      Say { x: 20; y: 16; width: parent.width - 60; text: th.modelData[1]; weight: Font.Medium; color: th.p[4] }
      Icon { visible: th.here; name: "check_circle"; on: true; size: 24; color: th.p[6]; anchors { right: parent.right; top: parent.top; margins: 14 } }
      Row { x: 20; y: 56; spacing: 6; Repeater { model: [6, 2, 5, 7, 8]; Rectangle { required property int modelData; width: modelData === 6 ? 44 : 22; height: 22; radius: 11; color: th.p[modelData] } } }
      SetFocus { out: 3 }
      MouseArea { id: tm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: th.pick() }
    }
  }
}
