import QtQuick
import QtQuick.Layouts
import qs.core
import qs.ui
// A row that only says something.
SetRow {
  id: root
  property string value
  Say { text: root.value; color: Theme.dim; horizontalAlignment: Text.AlignRight; wrapMode: Text.Wrap; maximumLineCount: 2; Layout.maximumWidth: root.width / 2 - 20 }
  label: title + ", " + value
}
