import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
// A rounded stack of rows.
ClippingRectangle {
  default property alias rows: col.data
  Layout.fillWidth: true
  implicitHeight: col.implicitHeight
  radius: Math.min(24, Theme.inner + 4); color: "transparent"
  ColumnLayout { id: col; width: parent.width; spacing: 3 }
}
