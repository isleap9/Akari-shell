import QtQuick
import QtQuick.Layouts
import qs.core
import qs.services
import qs.ui

// Every search option Wallhaven's API takes, for the wallpaper switcher's Wallhaven view.
Item {
  id: root
  signal applied()
  function loadFields() { body.refresh() }
  Component.onCompleted: loadFields()

  ColumnLayout {
    anchors.fill: parent
    spacing: 8
    RowLayout {
      Layout.fillWidth: true
      spacing: 8
      Btn { h: 36; on: true; icon: "check"; text: "Apply filters"; onClicked: root.applied() }
      Btn { h: 36; icon: "restart_alt"; text: "Reset"; onClicked: { Wallhaven.resetFilters(); root.loadFields() } }
      Say {
        Layout.fillWidth: true
        elide: Text.ElideRight
        text: Wallhaven.issue ? Wallhaven.issue
          : Wallhaven.filterCount ? Wallhaven.filterCount + " filter" + (Wallhaven.filterCount === 1 ? "" : "s") + " on"
          : "All filters are at their defaults"
        pt: 11; color: Wallhaven.issue ? Theme.bad : Theme.dim
      }
    }
    Flickable {
      id: flick
      Layout.fillWidth: true; Layout.fillHeight: true
      clip: true; boundsBehavior: Flickable.StopAtBounds
      contentWidth: width
      contentHeight: body.implicitHeight
      HavenFiltersBody {
        id: body
        width: flick.width - 14
        settings: false
        onApplied: root.applied()
      }
    }
  }
}
