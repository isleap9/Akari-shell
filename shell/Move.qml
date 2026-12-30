import QtQuick
// The one movement curve. Bounce and length come from Settings > Appearance > Motion.
NumberAnimation {
  property int base: 420
  duration: Theme.ms(base)
  easing.type: Theme.bounce > 0.02 ? Easing.OutBack : Easing.OutQuint
  easing.overshoot: Theme.bounce
}
