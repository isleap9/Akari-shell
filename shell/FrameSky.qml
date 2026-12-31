import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris

// The Weather tab of the frame's dashboard.
Item {
  id: tab
  required property var bar
  component Box: Rectangle { radius: 28; color: Theme.card }
  component Mid: Say { horizontalAlignment: Text.AlignHCenter }
  component Fact: Box {
    id: fact
    property string icon
    property string label
    property string value
    property color ink
    Layout.fillWidth: true; Layout.preferredWidth: 1; implicitHeight: 60; radius: 12
    Row { anchors.centerIn: parent; spacing: 12; Icon { anchors.verticalCenter: parent.verticalCenter; name: fact.icon; size: 32; color: fact.ink } Column { anchors.verticalCenter: parent.verticalCenter; Say { text: fact.label; opacity: 0.7 } Say { text: fact.value; weight: Font.DemiBold } } }
  }
  component Sun: Row { id: sun; property string icon; property string label; property string value; spacing: 8; Icon { name: sun.icon; size: 48; color: Theme.third } Column { anchors.verticalCenter: parent.verticalCenter; Say { text: sun.label; color: Theme.dim } Say { text: sun.value; weight: Font.DemiBold } } }
  implicitWidth: 840; implicitHeight: Weather.ok ? col.implicitHeight : 200
  Mid { visible: !Weather.ok; anchors.centerIn: parent; width: 500; wrapMode: Text.Wrap; pt: 16; color: Theme.dim; text: Cfg.o.weather.on ? Weather.error || "Loading..." : "Weather is off" }
  ColumnLayout {
    id: col
    visible: Weather.ok; width: parent.width; spacing: 12
    RowLayout {
      Layout.fillWidth: true; Layout.leftMargin: 16; Layout.rightMargin: 16; spacing: 20
      ColumnLayout { spacing: 4; Say { text: Weather.place; pt: 28; weight: Font.DemiBold } Say { text: Qt.formatDate(new Date(), "dddd, MMMM d"); color: Theme.dim } }
      Item { Layout.fillWidth: true }
      Sun { icon: "wb_twilight"; label: "Sunrise"; value: Weather.days[0]?.rise ?? "--" }
      Sun { icon: "bedtime"; label: "Sunset"; value: Weather.days[0]?.set ?? "--" }
    }
    Box {
      Layout.fillWidth: true; implicitHeight: 152; radius: 56
      Row {
        anchors.centerIn: parent; spacing: 20
        Icon { anchors.verticalCenter: parent.verticalCenter; name: Weather.icon; size: 144; color: Theme.second }
        Column { anchors.verticalCenter: parent.verticalCenter; spacing: -8; Say { text: Weather.ok ? Weather.now.t + Weather.unit : ""; pt: 56; weight: Font.Medium; color: Theme.accent } Say { leftPadding: 4; text: Weather.text; pt: 14; color: Theme.dim } }
      }
    }
    RowLayout {
      Layout.fillWidth: true; spacing: 12
      Fact { icon: "water_drop"; label: "Humidity"; value: Math.round(Weather.now?.wet ?? 0) + "%"; ink: Theme.second }
      Fact { icon: "thermostat"; label: "Feels like"; value: (Weather.now?.feels ?? 0) + Weather.unit; ink: Theme.accent }
      Fact { icon: "air"; label: "Wind"; value: (Weather.now?.wind ?? 0) + (Weather.unit === "°F" ? " mph" : " km/h"); ink: Theme.third }
    }
    Say { Layout.topMargin: 12; Layout.leftMargin: 12; text: Weather.days.length + "-day forecast"; pt: 14; weight: Font.DemiBold }
    RowLayout {
      Layout.fillWidth: true; spacing: 12
      Repeater {
        model: Weather.days
        Box {
          id: dd
          required property var modelData
          required property int index
          readonly property date d: new Date(modelData.d + "T12:00")
          Layout.fillWidth: true; Layout.preferredWidth: 1; implicitHeight: fc.implicitHeight + 24; radius: 16
          Column {
            id: fc
            anchors.centerIn: parent; spacing: 8
            Mid { anchors.horizontalCenter: parent.horizontalCenter; text: dd.index ? Qt.formatDate(dd.d, "ddd") : "Today"; pt: 14; weight: Font.DemiBold; color: Theme.accent }
            Mid { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDate(dd.d, "MMM d"); opacity: 0.7; color: Theme.dim }
            Icon { anchors.horizontalCenter: parent.horizontalCenter; name: Weather.iconFor(dd.modelData.code, true); size: 48; color: Theme.second }
            Mid { anchors.horizontalCenter: parent.horizontalCenter; text: dd.modelData.lo + "° / " + dd.modelData.hi + "°"; weight: Font.DemiBold; color: Theme.third }
          }
        }
      }
    }
  }
}
