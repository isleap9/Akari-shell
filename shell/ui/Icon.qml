import QtQuick
import qs.core
// A Material Symbol by name: Icon { name: "wifi"; size: 22; on: true }
Text {
  property string name
  property int size: Theme.size + 9
  property bool on: false
  property real fill: on || Cfg.o.icons.fill ? 1 : 0
  Behavior on fill { NumberAnimation { duration: Theme.ms(220); easing.type: Easing.OutCubic } }
  text: name
  color: Theme.fg
  width: size; height: size
  horizontalAlignment: Text.AlignHCenter
  verticalAlignment: Text.AlignVCenter
  font.family: "Material Symbols " + Cfg.o.icons.style
  font.pixelSize: size
  font.variableAxes: ({ FILL: Math.round(fill * 20) / 20, wght: Cfg.o.icons.weight, opsz: Math.min(48, Math.max(20, size)), GRAD: 0 })
  renderType: Text.NativeRendering // the default renderer tears holes in filled symbols
  textFormat: Text.PlainText
}
