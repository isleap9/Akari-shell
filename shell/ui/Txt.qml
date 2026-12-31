import QtQuick
import qs.core
Text {
  property int step: 0          // offset from the base text size
  property int weight: Font.Normal
  property string family: Theme.font
  // Qt fakes extra bold on top of Google Sans' real bold, so its weight is set on the font's own axis instead.
  readonly property bool axis: family === "Google Sans"
  color: Theme.fg
  font.family: family
  font.pixelSize: Theme.size + step
  font.weight: axis ? Font.Normal : weight
  font.variableAxes: axis ? ({ wght: weight }) : ({})
  renderType: Text.NativeRendering
  textFormat: Text.PlainText
  elide: Text.ElideRight
  verticalAlignment: Text.AlignVCenter
}
