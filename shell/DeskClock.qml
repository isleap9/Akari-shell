import QtQuick
import Quickshell

// The clock on the wallpaper: a Material cookie with hands, or big digits.
Item {
  id: root
  readonly property var c: Cfg.o.desk
  readonly property int s: c.size
  readonly property string where: c.pos
  visible: c.on
  readonly property bool sky: c.weather && Weather.ok
  implicitWidth: Math.max(c.style === "cookie" ? s : digits.implicitWidth, sky ? chip.width : 0)
  implicitHeight: (c.style === "cookie" ? s : digits.implicitHeight) + (sky ? chip.height + 14 : 0)
  Rectangle {
    id: chip
    visible: root.sky; anchors { bottom: parent.bottom; horizontalCenter: root.c.style === "cookie" ? parent.horizontalCenter : undefined }
    width: sk.implicitWidth + 32; height: 44; radius: 22; color: Theme.secondC
    Row {
      id: sk
      anchors.centerIn: parent; spacing: 8
      Icon { name: Weather.icon; on: true; color: Theme.accent; anchors.verticalCenter: parent.verticalCenter }
      Txt { text: root.sky ? Weather.now.t + "°" : ""; step: 2; weight: Font.Bold; color: Theme.secondInk; anchors.verticalCenter: parent.verticalCenter }
      Txt { text: Weather.text; step: -1; color: Theme.secondInk; anchors.verticalCenter: parent.verticalCenter }
    }
  }
  SystemClock { id: t; enabled: root.c.on; precision: root.c.seconds && root.c.style === "cookie" ? SystemClock.Seconds : SystemClock.Minutes }

  component Hand: Item {
    property real angle; property real reach; property real thick; property color tone
    anchors.fill: parent; rotation: angle
    Behavior on rotation { RotationAnimation { direction: RotationAnimation.Clockwise; duration: Theme.ms(400); easing.type: Easing.OutBack } }
    Rectangle { x: (parent.width - width) / 2; y: parent.height / 2 - height + width / 2; width: root.s * thick; height: root.s * reach; radius: width / 2; color: tone }
  }
  Item {
    visible: root.c.style === "cookie"
    width: root.s; height: root.s; anchors.horizontalCenter: parent.horizontalCenter
    MShape { anchors.fill: parent; color: Theme.secondC }
    Repeater {
      model: root.c.marks ? 12 : 0
      Item {
        required property int index
        anchors.fill: parent; rotation: index * 30
        Rectangle { x: (parent.width - width) / 2; y: root.s * 0.1; width: index % 3 ? root.s * 0.022 : root.s * 0.03; height: index % 3 ? width : root.s * 0.07; radius: width / 2; color: Theme.secondInk; opacity: index % 3 ? 0.45 : 0.8 }
      }
    }
    Hand { angle: t.hours % 12 * 30 + t.minutes / 2; reach: 0.27; thick: 0.09; tone: Theme.accent }
    Hand { angle: t.minutes * 6; reach: 0.38; thick: 0.09; tone: Theme.third }
    Item {
      visible: root.c.seconds; anchors.fill: parent; rotation: t.seconds * 6
      Rectangle { x: (parent.width - width) / 2; y: root.s * 0.13; width: root.s * 0.06; height: width; radius: width / 2; color: Theme.primaryInk }
    }
    Rectangle { anchors.centerIn: parent; width: root.s * 0.035; height: width; radius: width / 2; color: Theme.secondC }
    MShape {
      visible: root.c.date; size: root.s * 0.27; kind: "burst"; color: Theme.primaryC
      anchors { right: parent.right; bottom: parent.bottom; margins: root.s * 0.02 }
      Txt { anchors.centerIn: parent; text: t.date.getDate(); font.pixelSize: root.s * 0.12; weight: Font.Bold; color: Theme.primaryInk }
    }
  }
  Column {
    id: digits
    visible: root.c.style === "digital"
    Txt { text: Qt.formatDateTime(t.date, Cfg.o.bar.clock.replace(":ss", "")); font.pixelSize: root.s * 0.5; weight: Font.Bold; color: Theme.primaryC; style: Text.Outline; styleColor: Theme.tint(Theme.bg, 0.12) }
    Txt { visible: root.c.date; text: Qt.formatDate(t.date, "dddd d MMMM"); font.pixelSize: root.s * 0.11; weight: Font.DemiBold; color: Theme.primaryC }
  }
}
