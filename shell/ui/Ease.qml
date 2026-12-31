import QtQuick
import qs.core
// Material's effects curve, for fades and corners: 200 ms, or 300 with `slow`. Move is the one for things that travel.
NumberAnimation {
  property bool slow: false
  duration: Theme.ms(slow ? 300 : 200)
  easing.type: Easing.BezierSpline
  easing.bezierCurve: slow ? [0.34, 0.88, 0.34, 1, 1, 1] : [0.34, 0.8, 0.34, 1, 1, 1]
}
