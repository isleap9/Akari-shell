import QtQuick
import Quickshell
// One level of a tray icon's menu. Submenus open in place, underneath their row.
Column {
  id: root
  property var menu
  property int depth: 0
  signal done()
  spacing: 2
  QsMenuOpener { id: opener; menu: root.menu }
  Repeater {
    model: opener.children
    Column {
      id: entry
      required property var modelData
      property bool open: false
      readonly property bool checkable: modelData.buttonType !== QsMenuButtonType.None
      width: root.width
      Item { visible: entry.modelData.isSeparator; width: parent.width; height: 13; Rectangle { anchors.centerIn: parent; width: parent.width - 24; height: 1; color: Theme.ctl } }
      Rectangle {
        id: row
        visible: !entry.modelData.isSeparator
        width: parent.width; height: entry.modelData.enabled ? 44 : 34; radius: 16
        color: "transparent"
        border.width: activeFocus ? 2 : 0; border.color: Theme.accent
        activeFocusOnTab: entry.modelData.enabled
        Accessible.role: Accessible.MenuItem; Accessible.name: entry.modelData.text
        Keys.onReturnPressed: go()
        Keys.onSpacePressed: go()
        function go() {
          if (!entry.modelData.enabled) return
          if (entry.modelData.hasChildren) { entry.open = !entry.open; return }
          entry.modelData.triggered()
          root.done()
        }
        Row {
          id: line
          x: 14 + root.depth * 14; spacing: 12; anchors.verticalCenter: parent.verticalCenter
          Icon {
            visible: entry.checkable; anchors.verticalCenter: parent.verticalCenter; size: 20
            readonly property bool set: entry.modelData.checkState === Qt.Checked
            on: set; color: set ? Theme.accent : Theme.dim
            name: entry.modelData.buttonType === QsMenuButtonType.RadioButton ? (set ? "radio_button_checked" : "radio_button_unchecked") : (set ? "check_box" : "check_box_outline_blank")
          }
          AppIcon { visible: !!entry.modelData.icon; source: entry.modelData.icon; size: 20; anchors.verticalCenter: parent.verticalCenter }
          Txt {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, row.width - line.x - x - (entry.modelData.hasChildren ? 44 : 14))
            text: entry.modelData.text; step: entry.modelData.enabled ? 0 : -1
            weight: entry.modelData.enabled ? Font.Medium : Font.Normal; color: entry.modelData.enabled ? Theme.fg : Theme.dim
          }
        }
        Icon { visible: entry.modelData.hasChildren; name: entry.open ? "expand_less" : "expand_more"; size: 20; color: Theme.dim; anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } }
        Ripple { area: m }
        MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; enabled: entry.modelData.enabled; cursorShape: Qt.PointingHandCursor; onClicked: row.go() }
      }
      Loader {
        id: sub
        width: parent.width
        active: entry.open
        visible: active
        onActiveChanged: if (active) setSource("TrayMenu.qml", { menu: entry.modelData, depth: root.depth + 1 })
        Connections { target: sub.item; ignoreUnknownSignals: true; function onDone() { root.done() } }
      }
    }
  }
}
