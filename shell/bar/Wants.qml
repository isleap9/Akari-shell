import QtQuick
// Tells a service that something shows it: raises its `users` while `on`, and lowers it again.
QtObject {
  property var of
  property bool on
  property bool counted: false
  function count() { if (!of || on === counted) return; counted = on; of.users += on ? 1 : -1 }
  onOnChanged: count()
  Component.onCompleted: count()
  Component.onDestruction: if (counted) of.users--
}
