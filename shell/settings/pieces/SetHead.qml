import QtQuick
import QtQuick.Layouts
import qs.core
import qs.ui
// The small heading above a group of rows, in a column with 2 px between its items.
Say {
  property bool first: false
  Layout.fillWidth: true; Layout.leftMargin: 8; Layout.bottomMargin: 4; Layout.topMargin: first ? 0 : 18
  weight: Font.Medium; color: Theme.dim
  Accessible.role: Accessible.Heading; Accessible.name: text
}
