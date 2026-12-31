import QtQuick
import QtQuick.Layouts
import Quickshell
// The assistant panel.
Item {
  id: root
  required property var bar
  implicitWidth: 520; implicitHeight: 600
  ColumnLayout {
    anchors { fill: parent; margins: 16 }
    spacing: 10
    RowLayout {
      MShape { size: 40; color: Theme.primaryC; turn: Ai.busy ? 120 : 0; Behavior on turn { Move { base: 900 } } Icon { anchors.centerIn: parent; name: "auto_awesome"; on: true; size: 22; color: Theme.primaryInk } }
      Txt { Layout.fillWidth: true; Layout.leftMargin: 4; text: Cfg.o.ai.model; weight: Font.Bold }
      Btn { icon: "settings"; Accessible.name: "Settings"; onClicked: { root.bar.close(); Sys.sh("qs -c akari ipc call shell page assistant") } }
      Btn { icon: "delete_sweep"; Accessible.name: "Start over"; enabled: Ai.talk.length > 0; onClicked: Ai.clear() }
    }
    ListView {
      id: list
      Layout.fillWidth: true; Layout.fillHeight: true; clip: true; spacing: 8; model: Ai.talk
      onCountChanged: Qt.callLater(positionViewAtEnd)
      onContentHeightChanged: if (Ai.busy) Qt.callLater(positionViewAtEnd)
      delegate: Item {
        id: m
        required property var modelData
        readonly property bool me: modelData.who === "user"
        width: ListView.view.width; height: bub.height
        Rectangle {
          id: bub
          anchors.right: m.me ? parent.right : undefined
          width: Math.min(parent.width * (m.me ? 0.8 : 1), tx.implicitWidth + 32); height: tx.implicitHeight + 24
          radius: 22; bottomRightRadius: m.me ? 6 : 22; bottomLeftRadius: m.me ? 22 : 6; color: m.me ? Theme.secondC : Theme.card
          TextEdit { id: tx; x: 16; y: 12; width: m.width * (m.me ? 0.8 : 1) - 32; readOnly: true; selectByMouse: true; wrapMode: Text.Wrap; textFormat: m.me ? TextEdit.PlainText : TextEdit.MarkdownText; text: m.modelData.text || "…"; color: m.me ? Theme.secondInk : Theme.fg; selectionColor: Theme.accent; selectedTextColor: Theme.ink; font.family: Theme.font; font.pixelSize: Theme.size }
        }
      }
      Column { visible: !Ai.talk.length; anchors.centerIn: parent; spacing: 10; MShape { anchors.horizontalCenter: parent.horizontalCenter; size: 88; color: Theme.card; Icon { anchors.centerIn: parent; name: "auto_awesome"; size: 40; color: Theme.dim } } Txt { text: "Ask anything"; color: Theme.dim; anchors.horizontalCenter: parent.horizontalCenter } }
    }
    Field { id: f; Layout.fillWidth: true; implicitHeight: 52; icon: "chat"; hint: "Message"; Component.onCompleted: input.forceActiveFocus(); input.Keys.onReturnPressed: { Ai.ask(text); text = "" } input.Keys.onEscapePressed: root.bar.close() }
  }
}
