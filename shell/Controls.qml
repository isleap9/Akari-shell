import QtQuick
import QtQuick.Layouts
import Quickshell

// Quick settings and notifications. Right click a tile to open its settings page.
Item {
  id: root
  required property var bar
  implicitWidth: 420; implicitHeight: body.implicitHeight + 40
  function page(id) { bar.close(); Sys.sh("qs -c akari ipc call shell page " + id) }
  ColumnLayout {
    id: body
    anchors { fill: parent; margins: 20 }
    spacing: 12
    RowLayout {
      spacing: 6
      MShape {
        size: 48; color: Theme.thirdC
        Txt { anchors.centerIn: parent; text: (Quickshell.env("USER") ?? "?").charAt(0).toUpperCase(); step: 5; weight: Font.Bold; color: Theme.thirdInk }
      }
      ColumnLayout {
        Layout.leftMargin: 8; spacing: 0
        Txt { Layout.fillWidth: true; text: Quickshell.env("USER") ?? ""; step: 2; weight: Font.Bold }
        Txt { Layout.fillWidth: true; text: Qt.formatDate(new Date(), "dddd d MMMM"); step: -2; color: Theme.dim }
      }
      Btn { h: 44; icon: "settings"; onClicked: root.page("bar") }
      Btn { h: 44; icon: "lock"; onClicked: { root.bar.close(); Sys.lock() } }
      Btn { h: 44; danger: true; icon: "power_settings_new"; onClicked: root.bar.open("session", null) }
    }
    Tiles { Layout.fillWidth: true; onPage: (id) => root.page(id) }
    RowLayout {
      spacing: 8
      Slide { Layout.fillWidth: true; h: 44; icon: Sys.volumeIcon; to: Sys.maxVolume; value: Sys.muted ? 0 : Sys.volume; onMoved: (v) => Sys.setVolume(v) }
      Btn { h: 52; icon: "tune"; onClicked: root.page("sound") }
    }
    RowLayout {
      Layout.topMargin: 4
      Txt { Layout.fillWidth: true; text: Notifs.count ? "Notifications" : "No notifications"; weight: Font.Bold; color: Notifs.count ? Theme.fg : Theme.dim }
      Btn { h: 32; visible: Notifs.count > 0; text: "Clear"; onClicked: Notifs.clear() }
    }
    ListView {
      Layout.fillWidth: true; Layout.fillHeight: true
      Layout.preferredHeight: Math.min(contentHeight, 300)
      visible: Notifs.count > 0
      clip: true; spacing: 3
      model: ScriptModel { values: Notifs.all.slice().reverse() }
      delegate: Notif {
        required property var modelData
        required property int index
        n: modelData; width: ListView.view.width
        // One grouped list: big corners at the ends, small ones between.
        topLeftRadius: index === 0 ? 20 : 5; topRightRadius: topLeftRadius
        bottomLeftRadius: index === ListView.view.count - 1 ? 20 : 5; bottomRightRadius: bottomLeftRadius
      }
      remove: Transition { NumberAnimation { property: "opacity"; to: 0; duration: Theme.ms(160) } }
      displaced: Transition { Move { property: "y"; base: 280 } }
    }
    Item { Layout.fillHeight: true; visible: !Notifs.count }
  }
}
