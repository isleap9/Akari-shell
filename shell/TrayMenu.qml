import QtQuick
import Quickshell
// A tray icon's menu off the frame: a submenu takes the menu's place, with a way back underneath.
Item {
  id: root
  property var menu
  property var path: []            // the submenus that are open, outermost first
  signal done()
  readonly property int wide: 280
  readonly property Item page: levels.count > path.length ? levels.itemAt(path.length) : null
  onMenuChanged: path = []
  implicitWidth: wide + 16; implicitHeight: page?.implicitHeight ?? 0
  Repeater {
    id: levels
    model: root.path.length + 1    // outer levels stay loaded, or their submenus would vanish
    Column {
      id: level
      required property int index
      readonly property bool front: index === root.path.length
      padding: 8; spacing: 2
      visible: front; opacity: 0; scale: 0.8
      function show() { if (front) { opacity = 0; scale = 0.8; pop.restart() } }
      onFrontChanged: show()
      Component.onCompleted: show()
      ParallelAnimation { id: pop; NumberAnimation { target: level; property: "opacity"; to: 1; duration: Theme.ms(200) } Move { target: level; property: "scale"; to: 1; base: 440 } }
      QsMenuOpener { id: opener; menu: level.index ? root.path[level.index - 1] ?? null : root.menu }
      Repeater {
        model: opener.children
        Item {
          id: row
          required property var modelData
          readonly property bool line: modelData.isSeparator
          readonly property bool checkable: !line && modelData.buttonType !== QsMenuButtonType.None
          readonly property color ink: modelData.enabled ? Theme.fg : Theme.dim
          width: root.wide; height: line ? 13 : (modelData.enabled ? 44 : 34)
          activeFocusOnTab: !line && modelData.enabled
          Accessible.role: line ? Accessible.Separator : Accessible.MenuItem; Accessible.name: modelData.text
          Keys.onReturnPressed: go()
          Keys.onEnterPressed: go()
          Keys.onSpacePressed: go()
          function go() { if (!modelData.enabled) return; if (modelData.hasChildren) root.path = root.path.concat([modelData]); else { modelData.triggered(); root.done() } }
          Rectangle { visible: row.line; anchors.centerIn: parent; width: parent.width - 24; height: 1; color: Theme.faint }
          Rectangle { visible: !row.line; anchors { fill: parent; margins: -2; leftMargin: -8; rightMargin: -8 } radius: 16; color: "transparent"; border { width: row.activeFocus ? 2 : 0; color: Theme.accent } Ripple { area: rm } }
          Row {
            id: lead
            x: 14; spacing: 12; height: parent.height
            AppIcon { visible: !row.line && !!row.modelData.icon; source: row.modelData.icon; size: 20; anchors.verticalCenter: parent.verticalCenter }
            Icon {
              visible: row.checkable; size: 20; anchors.verticalCenter: parent.verticalCenter
              readonly property bool set: row.modelData.checkState === Qt.Checked
              on: set; color: set ? Theme.accent : Theme.dim
              name: row.modelData.buttonType === QsMenuButtonType.RadioButton ? (set ? "radio_button_checked" : "radio_button_unchecked") : (set ? "check_box" : "check_box_outline_blank")
            }
            Txt {
              id: name; anchors.verticalCenter: parent.verticalCenter
              text: row.modelData.text; color: row.ink; step: row.modelData.enabled ? 0 : -1; weight: row.modelData.enabled ? Font.Medium : Font.Normal
              width: Math.min(implicitWidth, root.wide - lead.x - name.x - (more.visible ? 34 : 14))
            }
          }
          Icon { id: more; visible: !row.line && row.modelData.hasChildren; anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } name: "chevron_right"; size: 20; color: row.ink }
          MouseArea { id: rm; anchors { fill: parent; margins: -2; leftMargin: -8; rightMargin: -8 } hoverEnabled: true; enabled: !row.line && row.modelData.enabled; cursorShape: Qt.PointingHandCursor; onClicked: row.go() }
        }
      }
      Item {
        visible: level.index > 0; width: chip.width; height: chip.height + 8
        Rectangle {
          id: chip
          y: 4; width: back.implicitWidth + 32; height: 36; radius: 18; color: Theme.secondC
          border.width: bm.activeFocus ? 2 : 0; border.color: Theme.accent
          Row { id: back; anchors.centerIn: parent; spacing: 2; Icon { name: "chevron_left"; size: 20; color: Theme.secondInk; anchors.verticalCenter: parent.verticalCenter } Txt { text: "Back"; color: Theme.secondInk; weight: Font.Medium; anchors.verticalCenter: parent.verticalCenter } }
          Ripple { area: bm; ink: Theme.secondInk; radius: chip.radius }
          MouseArea {
            id: bm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
            activeFocusOnTab: true; Accessible.role: Accessible.Button; Accessible.name: "Back"
            Keys.onReturnPressed: root.path = root.path.slice(0, -1)
            Keys.onEnterPressed: root.path = root.path.slice(0, -1)
            Keys.onSpacePressed: root.path = root.path.slice(0, -1)
            onClicked: root.path = root.path.slice(0, -1)
          }
        }
      }
    }
  }
}
