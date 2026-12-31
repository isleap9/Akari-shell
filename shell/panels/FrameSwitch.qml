import QtQuick
import QtQuick.Layouts
import qs.ui
// A labelled switch in one of the frame's small panels.
RowLayout { id: sw; property string label; property bool on: false; signal toggled(); Layout.fillWidth: true; spacing: 12; Say { Layout.fillWidth: true; text: sw.label } Flip { on: sw.on; onToggled: sw.toggled() } }
