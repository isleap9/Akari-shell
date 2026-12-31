import QtQuick
import Quickshell
import qs.core
import qs.ui
// A tray icon's menu on the frame: plain rows. A submenu takes the menu's place, with a way back underneath.
Item {
  id: root
  property var menu
  property var path: []            // the submenus that are open, outermost first
  signal done()
  readonly property int wide: 300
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
      padding: 8; spacing: 8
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
          readonly property color ink: modelData.enabled ? Theme.fg : Theme.line
          width: root.wide; height: line ? 1 : name.implicitHeight
          activeFocusOnTab: !line && modelData.enabled
          Accessible.role: line ? Accessible.Separator : Accessible.MenuItem; Accessible.name: modelData.text
          Keys.onReturnPressed: go()
          Keys.onEnterPressed: go()
          Keys.onSpacePressed: go()
          function go() { if (!modelData.enabled) return; if (modelData.hasChildren) root.path = root.path.concat([modelData]); else { modelData.triggered(); root.done() } }
          Rectangle { visible: row.line; anchors.fill: parent; color: Theme.faint }
          Rectangle { visible: !row.line; anchors { fill: parent; margins: -2; leftMargin: -8; rightMargin: -8 } radius: height / 2; color: "transparent"; border { width: row.activeFocus ? 2 : 0; color: Theme.accent } Ripple { area: rm } }
          Row {
            id: lead
            spacing: 12; height: parent.height
            AppIcon { visible: !row.line && !!row.modelData.icon; source: row.modelData.icon; size: 20; anchors.verticalCenter: parent.verticalCenter }
            Icon {
              visible: row.checkable; size: 20; anchors.verticalCenter: parent.verticalCenter
              readonly property bool set: row.modelData.checkState === Qt.Checked
              name: row.modelData.buttonType === QsMenuButtonType.RadioButton ? (set ? "radio_button_checked" : "radio_button_unchecked") : (set ? "check_box" : "check_box_outline_blank"); color: set ? Theme.accent : row.ink
            }
            Say { id: name; visible: !row.line; text: row.modelData.text; color: row.ink; width: Math.min(implicitWidth, root.wide - x - (more.visible ? 32 : 0)) }
          }
          Icon { id: more; visible: !row.line && row.modelData.hasChildren; anchors { right: parent.right; verticalCenter: parent.verticalCenter } name: "chevron_right"; size: 20; color: row.ink }
          MouseArea { id: rm; anchors { fill: parent; margins: -2; leftMargin: -8; rightMargin: -8 } hoverEnabled: true; enabled: !row.line && row.modelData.enabled; cursorShape: Qt.PointingHandCursor; onClicked: row.go() }
        }
      }
      Item {
        visible: level.index > 0; width: back.implicitWidth; height: back.implicitHeight + 4
        Rectangle { anchors { fill: back; margins: -2; leftMargin: -8; rightMargin: -16 } radius: height / 2; color: Theme.secondC; border.width: bm.activeFocus ? 2 : 0; border.color: Theme.accent; Ripple { area: bm; ink: Theme.secondInk } MouseArea {
            id: bm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
            activeFocusOnTab: true; Accessible.role: Accessible.Button; Accessible.name: "Back"
            Keys.onReturnPressed: root.path = root.path.slice(0, -1)
            Keys.onEnterPressed: root.path = root.path.slice(0, -1)
            Keys.onSpacePressed: root.path = root.path.slice(0, -1)
            onClicked: root.path = root.path.slice(0, -1)
          } }
        Row { id: back; y: 4; Icon { name: "chevron_left"; size: 20; color: Theme.secondInk; anchors.verticalCenter: parent.verticalCenter } Say { text: "Back"; color: Theme.secondInk; anchors.verticalCenter: parent.verticalCenter } }
      }
    }
  }
}
