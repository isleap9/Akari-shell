import QtQuick
import Quickshell
import qs.core
import qs.ui
// The list of apps inside a SetPop. options: [[desktop id, name], ...]. Something that isn't a desktop entry brings its own icon and hint: [value, name, icon, hint].
FocusScope {
  id: root
  focus: true
  property var options: []
  property var value
  property string empty: "No apps for this are installed"
  signal picked(var value)
  onActiveFocusChanged: if (activeFocus && q.visible && !q.input.activeFocus && !list.activeFocus) q.input.forceActiveFocus()
  SetInput { id: q; visible: root.options.length > 7; width: parent.width; icon: "search"; hint: "Search"; input.Keys.onDownPressed: list.incrementCurrentIndex(); input.Keys.onUpPressed: list.decrementCurrentIndex(); onReturned: if (list.count) root.picked(list.model[Math.max(0, list.currentIndex)][0]) }
  Say { visible: !list.count; anchors.centerIn: parent; width: parent.width - 24; text: root.options.length ? "No matches" : root.empty; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; color: Theme.secondInk }
  ListView {
    id: list
    anchors { fill: parent; topMargin: q.visible ? 44 : 0 }
    clip: true; boundsBehavior: Flickable.StopAtBounds; focus: !q.visible
    model: { const t = q.input.text.trim().toLowerCase(); return t ? root.options.filter((o) => o[1].toLowerCase().includes(t)) : root.options }
    Keys.onReturnPressed: if (count) root.picked(model[currentIndex][0])
    Keys.onSpacePressed: if (count) root.picked(model[currentIndex][0])
    delegate: Rectangle {
      id: app
      required property var modelData
      readonly property bool here: modelData[0] === root.value
      readonly property var entry: modelData.length > 2 ? null : DesktopEntries.byId(modelData[0].replace(/\.desktop$/, ""))
      readonly property color ink: here ? Theme.thirdInk : Theme.secondInk
      width: list.width; height: 56; radius: here ? 20 : 12
      color: here ? Theme.thirdC : ListView.isCurrentItem ? Theme.tint(Theme.fg, 0.08) : "transparent"
      Accessible.role: Accessible.ListItem; Accessible.name: modelData[1]; Accessible.selected: here
      SetWave { area: am; ink: app.ink }
      AppIcon { x: 12; anchors.verticalCenter: parent.verticalCenter; size: 32; icon: app.modelData[2] ?? app.entry?.icon ?? "" }
      Column {
        anchors { left: parent.left; right: parent.right; leftMargin: 56; rightMargin: 12; verticalCenter: parent.verticalCenter }
        Say { width: parent.width; text: app.modelData[1]; color: app.ink }
        Say { width: parent.width; visible: text; text: app.modelData[3] || app.entry?.comment || app.entry?.genericName || ""; pt: 11; color: app.ink; opacity: 0.75 }
      }
      MouseArea { id: am; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.picked(app.modelData[0]) }
    }
  }
}
