import QtQuick
import QtQuick.Controls.Basic
// Dropdown. options: [[value, label], ...]. Long lists get a search box.
Btn {
  id: root
  tail: "unfold_more"
  property var options: []
  property var value
  property bool fontPreview: false
  signal picked(var value)
  readonly property var match: options.find((o) => o[0] === value)
  text: match ? match[1] : value ? String(value) : "Choose…"
  onClicked: pop.opened ? pop.close() : pop.open()
  Popup {
    id: pop
    focus: true
    y: root.height + 6
    x: root.width - width
    width: Math.max(root.width, root.options.length > 9 ? 300 : 200)
    padding: 6
    margins: 12
    onOpened: { q.text = ""; list.currentIndex = root.options.findIndex((o) => o[0] === root.value); list.positionViewAtIndex(list.currentIndex, ListView.Center); if (q.visible) q.input.forceActiveFocus() }
    enter: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.ms(120) } NumberAnimation { property: "scale"; from: 0.94; to: 1; duration: Theme.ms(180); easing.type: Easing.OutCubic } }
    exit: Transition { NumberAnimation { property: "opacity"; to: 0; duration: Theme.ms(100) } }
    background: Rectangle { color: Theme.bg; radius: 22; border.width: 1; border.color: Theme.ctl }
    contentItem: Column {
      spacing: 6
      Field { id: q; visible: root.options.length > 9; width: parent.width; icon: "search"; hint: "Search" }
      ListView {
        id: list
        width: parent.width
        height: Math.min(contentHeight, 320)
        clip: true
        model: { const t = q.text.toLowerCase(); return t ? root.options.filter((o) => String(o[1]).toLowerCase().includes(t)) : root.options }
        delegate: Rectangle {
          id: opt
          required property var modelData
          readonly property bool chosen: modelData[0] === root.value
          width: list.width; height: 40; radius: 16
          color: chosen ? Theme.tint(Theme.accent, 0.18) : om.containsMouse ? Theme.card : "transparent"
          Txt { anchors { fill: parent; leftMargin: 14; rightMargin: 36 } text: opt.modelData[1]; step: -1; font.family: root.fontPreview ? opt.modelData[0] : Theme.font; font.weight: opt.chosen ? Font.Bold : Font.Normal }
          Icon { visible: opt.chosen; name: "check"; size: 18; color: Theme.accent; anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } }
          MouseArea { id: om; anchors.fill: parent; hoverEnabled: true; onClicked: { pop.close(); root.picked(opt.modelData[0]) } }
        }
      }
    }
  }
}
