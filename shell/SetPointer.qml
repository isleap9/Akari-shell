import QtQuick
import QtQuick.Layouts
// Settings > Mouse and pointer: the pointer theme.
Item {
  id: root
  implicitHeight: Sys.cursors.length ? flow.implicitHeight : none.implicitHeight
  SetEmpty { id: none; visible: !Sys.cursors.length; width: parent.width; first: true; last: true; icon: "arrow_selector_tool"; text: "No pointer themes in ~/.icons or /usr/share/icons" }
  Flow {
    id: flow
    width: parent.width; spacing: 8
    readonly property int across: width > 560 ? 4 : 3
    Repeater {
      model: Sys.cursors
      Rectangle {
        id: cu
        required property var modelData
        readonly property bool here: Cfg.o.pointer.theme === modelData[0]
        function pick() { Cfg.set("pointer.theme", modelData[0]) }
        width: Math.floor((flow.width - 8 * (flow.across - 1)) / flow.across); height: 116
        radius: cm.pressed ? 12 : here ? Theme.radius : Math.min(20, Theme.radius); color: here ? Theme.secondC : Theme.card
        Behavior on radius { Ease {} }
        activeFocusOnTab: true
        Accessible.role: Accessible.RadioButton; Accessible.name: modelData[1]; Accessible.checked: here; Accessible.onPressAction: pick()
        Keys.onReturnPressed: pick()
        Keys.onSpacePressed: pick()
        SetWave { area: cm }
        SetFocus {}
        CursorPic { anchors.horizontalCenter: parent.horizontalCenter; y: 42 - height / 2; path: modelData[2] ?? ""; size: Math.round(Math.max(18, Math.min(60, Cfg.o.pointer.size * 1.2))); color: cu.here ? Theme.accent : Theme.dim }
        Say { anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 12 } horizontalAlignment: Text.AlignHCenter; text: cu.modelData[1]; pt: 11; weight: Font.Medium; color: cu.here ? Theme.secondInk : Theme.fg }
        MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: cu.pick() }
      }
    }
  }
}
