import QtQuick
import QtQuick.Layouts
import qs.core
import qs.services
import qs.settings.pieces
import qs.ui
import qs.wallpaper

// Wallhaven's search options, in the settings window's own pieces.
SetBox {
  id: root
  signal applied()
  label: "Wallhaven filters"
  first: true; last: true
  implicitHeight: frame.implicitHeight + 48

  function refresh() { form.refresh() }
  function sync() { form.sync() }
  Component.onCompleted: refresh()

  Column {
    id: frame
    anchors { left: parent.left; right: parent.right; leftMargin: 20; rightMargin: 20; verticalCenter: parent.verticalCenter }
    spacing: 14

    RowLayout {
      width: parent.width
      spacing: 8
      SetTap { pt: 11; pad: 7; size: 20; icon: "check"; text: "Apply filters"; onClicked: root.applied() }
      SetTap { pt: 11; pad: 7; size: 20; icon: "restart_alt"; text: "Reset"; onClicked: { Wallhaven.resetFilters(); root.refresh() } }
      Say {
        Layout.fillWidth: true
        elide: Text.ElideRight
        text: Wallhaven.issue ? Wallhaven.issue
          : Wallhaven.filterCount ? Wallhaven.filterCount + " filter" + (Wallhaven.filterCount === 1 ? "" : "s") + " on"
          : "All filters are at their defaults"
        pt: 11; color: Wallhaven.issue ? Theme.bad : Theme.dim
      }
    }

    HavenFiltersBody {
      id: form
      width: parent.width
      settings: true
      onApplied: root.applied()
    }
  }
}
