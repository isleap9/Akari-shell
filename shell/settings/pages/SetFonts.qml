import QtQuick
import QtQuick.Layouts
import qs.core
import qs.settings.pieces
import qs.ui
// Settings > Colours & style > Fonts & icons: how the three families look.
SetBox {
  first: true; last: true; label: "Preview of your fonts"
  implicitHeight: col.implicitHeight + 40
  ColumnLayout {
    id: col
    anchors { left: parent.left; right: parent.right; margins: 20; verticalCenter: parent.verticalCenter }
    spacing: 8
    Say { Layout.fillWidth: true; text: "The quick brown fox"; pt: 28; weight: Font.Medium }
    Say { Layout.fillWidth: true; text: "Documents look like this, 0123456789"; pt: 14; family: Cfg.o.fonts.doc; color: Theme.dim }
    Say { Layout.fillWidth: true; text: "const mono = { il: 1, O0: 0 } // -> != =>"; pt: 14; family: Cfg.o.fonts.mono; color: Theme.dim }
  }
}
