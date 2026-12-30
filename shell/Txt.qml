import QtQuick
Text {
  property int step: 0          // offset from the base text size
  color: Theme.fg
  font.family: Theme.font
  font.pixelSize: Theme.size + step
  renderType: Text.QtRendering
  textFormat: Text.PlainText
  elide: Text.ElideRight
  verticalAlignment: Text.AlignVCenter
}
