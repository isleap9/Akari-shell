import QtQuick
// Lays its children in one line, along or down the bar. Not with a big column count: Qt adds a gap for the first empty
// column, which pushes everything off centre.
Grid {
  id: root
  property bool vertical: false
  // Both are cleared first, since one row and one column at once can't hold the children.
  function lay() { if (vertical) { rows = -1; columns = 1 } else { columns = -1; rows = 1 } }
  onVerticalChanged: lay()
  Component.onCompleted: lay()
}
