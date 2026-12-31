import QtQuick
import QtQuick.Layouts
import qs.core
import qs.settings.pieces
import qs.ui
import "../core/Places.js" as Places
// The left side: search, and a card for every page.
FocusScope {
  id: root
  property string page                 // the top page that is open
  property alias text: input.text
  readonly property bool searching: text.trim() !== ""
  signal go(string id)
  signal down()                        // from the search field into the results
  signal enter()
  function search() { input.forceActiveFocus(); input.selectAll() }
  Rectangle {
    id: field
    width: parent.width; height: Math.ceil(input.implicitHeight) + 32; radius: Math.min(height / 2, Theme.radius ? height / 2 : 0)
    color: Theme.bg; border.width: input.activeFocus ? 2 : 1; border.color: input.activeFocus ? Theme.accent : Theme.faint
    Behavior on border.color { ColorAnimation { duration: Theme.ms(300) } }
    MouseArea { id: fm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.IBeamCursor; onClicked: input.forceActiveFocus() }
    SetWave { area: fm; visible: !input.activeFocus }
    Icon { id: glass; x: 20; anchors.verticalCenter: parent.verticalCenter; name: "search"; size: 24; color: Theme.dim }
    TextInput {
      id: input
      anchors { left: glass.right; right: wipe.left; leftMargin: 12; rightMargin: 12; verticalCenter: parent.verticalCenter }
      clip: true; selectByMouse: true; activeFocusOnTab: true; focus: true
      font.family: Theme.font; font.pixelSize: Math.round(16 * Theme.size / 11.25); renderType: Text.NativeRendering
      color: Theme.fg; selectionColor: Theme.tint(Theme.accent, 0.4); selectedTextColor: Theme.fg
      Accessible.role: Accessible.EditableText; Accessible.name: "Search settings"
      Keys.onEscapePressed: (e) => { if (text) text = ""; else e.accepted = false }
      Keys.onDownPressed: root.searching ? root.down() : list.itemAt(0).forceActiveFocus()
      onAccepted: if (root.searching) root.enter()
      Say { anchors.fill: parent; text: "Search settings"; pt: 16; color: Theme.dim; opacity: input.text ? 0 : 1; Behavior on opacity { Ease {} } }
    }
    SetTap { id: wipe; anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } icon: "clear"; label: "Clear search"; tone: "text"; pad: 4; enabled: input.text !== ""; opacity: enabled ? 1 : 0; onClicked: { input.text = ""; input.forceActiveFocus() } Behavior on opacity { Ease {} } }
  }
  // The card of the open page never hides below the edge.
  onPageChanged: Qt.callLater(() => { const i = Places.TOP.findIndex((p) => p.id === page); if (list.itemAt(i)) scroll.reveal(list.itemAt(i), false) })
  SetFade {
    id: scroll
    anchors { fill: parent; topMargin: field.height; bottomMargin: -16 }
    topMargin: 16; bottomMargin: 16
    contentHeight: cards.implicitHeight
    ColumnLayout {
      id: cards
      width: parent.width; spacing: 4
      Repeater {
        id: list
        model: Places.TOP
        Rectangle {
          id: card
          required property var modelData
          required property int index
          readonly property bool here: modelData.id === root.page && !root.searching
          readonly property bool opens: index === 0 || Places.TOP[index - 1].cat !== modelData.cat
          readonly property bool ends: index === Places.TOP.length - 1 || Places.TOP[index + 1].cat !== modelData.cat
          readonly property real big: Theme.radius
          readonly property real small: Math.min(4, big)
          Layout.fillWidth: true; Layout.topMargin: index && opens ? 12 : 0
          implicitHeight: 2 * Math.ceil((words.implicitHeight + 32) / 2)
          color: here ? Theme.secondC : Theme.opacity < 1 ? Theme.tint(Theme.high, 0.6) : Theme.high
          topLeftRadius: cm.pressed ? 12 : here ? big * 8 / 7 : opens ? big : small; topRightRadius: topLeftRadius
          bottomLeftRadius: cm.pressed ? 12 : here ? big * 8 / 7 : ends ? big : small; bottomRightRadius: bottomLeftRadius
          Behavior on topLeftRadius { Ease {} }
          Behavior on bottomLeftRadius { Ease {} }
          Behavior on color { ColorAnimation { duration: Theme.ms(300) } }
          activeFocusOnTab: here || activeFocus || (index === 0 && root.searching)       // one Tab stop, arrows inside
          Accessible.role: Accessible.PageTab; Accessible.name: modelData.n; Accessible.description: modelData.s; Accessible.selected: here; Accessible.onPressAction: root.go(modelData.id)
          Keys.onUpPressed: { const n = list.itemAt(index - 1); if (n) n.forceActiveFocus(); else input.forceActiveFocus() }
          Keys.onDownPressed: list.itemAt(index + 1)?.forceActiveFocus()
          Keys.onReturnPressed: root.go(modelData.id)
          Keys.onEnterPressed: root.go(modelData.id)
          Keys.onSpacePressed: root.go(modelData.id)
          SetWave { area: cm; ink: card.here ? Theme.secondInk : Theme.fg }
          SetFocus {}
          RowLayout {
            anchors { fill: parent; margins: 16 }
            spacing: 12
            Rectangle {
              Layout.fillHeight: true; Layout.topMargin: -1; Layout.bottomMargin: -1; implicitWidth: height; radius: height / 2
              color: card.here ? Theme.accent : Theme.secondC
              Behavior on color { ColorAnimation { duration: Theme.ms(300) } }
              Icon { anchors.centerIn: parent; size: 24; name: card.modelData.icon; on: !card.modelData.noFill; color: card.here ? Theme.ink : Theme.secondInk }
            }
            ColumnLayout {
              id: words
              Layout.fillWidth: true; Layout.fillHeight: false; spacing: 0
              Say { Layout.fillWidth: true; text: card.modelData.n; pt: 14; color: card.here ? Theme.secondInk : Theme.fg }
              Say { Layout.fillWidth: true; text: card.modelData.s; pt: 11; color: Theme.dim }
            }
          }
          MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.go(card.modelData.id) }
        }
      }
    }
  }
}
