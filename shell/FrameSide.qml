import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
// The sidebar of the frame bar: waiting notifications on top, the utility cards underneath.
Item {
  id: root
  required property var bar
  property bool past: false
  property bool extras: false      // calendar, to-do, timer and notes
  // Under the island it is only as tall as what is in it.
  readonly property real news: past ? 380 : !Notifs.count ? 272 : Math.max(150, Math.min(460, list.contentHeight + 64 + 76))
  implicitWidth: 430; implicitHeight: bar.pod ? all.implicitHeight + 12 : 900
  ColumnLayout {
    id: all
    anchors { fill: parent; leftMargin: root.bar.flipped ? 6 : 16; topMargin: 6; rightMargin: root.bar.flipped ? 16 : 6; bottomMargin: 6 } spacing: 16
    Rectangle {
      Layout.fillWidth: true; Layout.fillHeight: true; Layout.minimumHeight: 80; implicitHeight: root.bar.pod ? root.news : 0; radius: 16; color: Theme.opacity < 1 ? Theme.tint(Theme.low, 0.45) : Theme.low
      RowLayout {
        id: head
        x: 16; y: 12; width: parent.width - 24; height: 28; spacing: 0
        Say { Layout.fillWidth: true; text: root.past ? "Earlier" : Notifs.count ? Notifs.count + (Notifs.count === 1 ? " notification" : " notifications") : "Notifications"; pt: 14; weight: Font.Medium; color: Theme.line }
        Pad { tone: "text"; icon: "event_note"; size: 20; pad: 5; ink: root.extras ? Theme.accent : Theme.line; Accessible.name: "Calendar, to-do, timer and notes"; onClicked: root.extras = !root.extras }
        Pad { tone: "text"; icon: "history"; size: 20; pad: 5; ink: root.past ? Theme.accent : Theme.line; Accessible.name: "Earlier notifications"; onClicked: root.past = !root.past }
      }
      ListView {
        id: list
        visible: !root.past
        anchors { fill: parent; margins: 12; topMargin: 52 }
        clip: true; spacing: 8; boundsBehavior: Flickable.StopAtBounds
        model: Notifs.groups.map((g) => g.app)
        delegate: FrameNotif { required property string modelData; width: ListView.view.width; list: Notifs.groups.find((g) => g.app === modelData)?.list ?? []; onClosed: drop() }
      }
      NotifList { visible: root.past; past: true; anchors { fill: parent; margins: 12; topMargin: 52 } }
      Column {
        visible: root.past ? !Notifs.past.length : !Notifs.count
        anchors.centerIn: parent; spacing: 20
        Image { id: dino; anchors.horizontalCenter: parent.horizontalCenter; width: 326; height: 143; source: Qt.resolvedUrl("art/dino.png"); sourceSize.width: 652; asynchronous: true; layer.enabled: true; layer.effect: MultiEffect { brightness: 1; colorization: 1; colorizationColor: Theme.faint } }
        Say { anchors.horizontalCenter: parent.horizontalCenter; text: "All up to date!"; pt: 24; weight: Font.Medium; color: Theme.faint }
      }
      Pad {
        readonly property bool any: root.past ? Notifs.past.length > 0 : Notifs.count > 0
        anchors { right: parent.right; bottom: parent.bottom; margins: 24 }
        round: false; icon: "clear_all"; size: 32; Accessible.name: "Clear"; visible: opacity > 0; opacity: any ? 1 : 0; scale: any ? 1 : 0.5
        Behavior on opacity { NumberAnimation { duration: Theme.ms(200) } }
        Behavior on scale { Move { base: 300 } }
        onClicked: root.past ? Notifs.forget() : Notifs.clear()
      }
    }
    Rectangle { visible: root.extras; Layout.fillWidth: true; implicitHeight: 316; radius: 16; color: Theme.card; SideTools { anchors { fill: parent; margins: 10 } } }
    Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Theme.faint }
    FrameTools { Layout.fillWidth: true; bar: root.bar }
  }
}
