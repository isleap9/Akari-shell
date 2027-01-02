import QtQuick
import qs.core
// The one movement curve: Material 3 Expressive's spatial springs.
// Length and bounce come from Settings > Colours & style > Shapes & motion.
NumberAnimation {
  property int base: 420
  readonly property bool quick: base < 330
  duration: Theme.ms(base * 1.15)
  easing.type: Easing.BezierSpline
  easing.bezierCurve: quick ? [0.42, 1 + 0.55 * Theme.bounce, 0.21, 0.97, 1, 1] : [0.38, 1 + 0.21 * Theme.bounce, 0.22, 1, 1, 1]
}
