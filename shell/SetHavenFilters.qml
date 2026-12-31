import QtQuick
import QtQuick.Layouts

// Wallhaven's search options, in the settings window's own pieces.
SetBox {
  id: root
  signal applied()
  label: "Wallhaven filters"
  first: true; last: true
  implicitHeight: body.implicitHeight + 48

  function inkFor(hex) {
    const r = parseInt(hex.slice(0, 2), 16), g = parseInt(hex.slice(2, 4), 16), b = parseInt(hex.slice(4, 6), 16)
    return (r * 299 + g * 587 + b * 114) / 1000 > 150 ? "#000000" : "#ffffff"
  }
  function refresh() {
    minField.input.text = Wallhaven.atleast
    exactField.input.text = Wallhaven.resolutions
    ratioField.input.text = Wallhaven.ratios
    seedField.input.text = Wallhaven.seed
    keyField.input.text = Wallhaven.apiKey
  }
  function sync() {
    Wallhaven.atleast = String(minField.text).trim()
    Wallhaven.resolutions = exactField.text
    Wallhaven.ratios = ratioField.text
    Wallhaven.seed = seedField.text
  }
  Component.onCompleted: refresh()
  Connections {
    target: Wallhaven
    function onApiKeyChanged() { if (!keyField.input.activeFocus) keyField.input.text = Wallhaven.apiKey }
  }

  Column {
    id: body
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

    Row {
      width: parent.width
      spacing: 24
      Column {
        width: (body.width - 24) / 2; spacing: 5
        Say { text: "Categories"; pt: 12; weight: Font.Medium; color: Theme.fg }
        Flow {
          width: parent.width; spacing: 6
          Repeater {
            model: [["general", "General"], ["anime", "Anime"], ["people", "People"]]
            SetTap {
              required property var modelData
              readonly property bool selected: modelData[0] === "general" ? Wallhaven.general : modelData[0] === "anime" ? Wallhaven.anime : Wallhaven.people
              pt: 11; pad: 6; tone: "tonal"; toggle: true; on: selected; text: modelData[1]
              onClicked: Wallhaven.toggleCategory(modelData[0])
            }
          }
        }
      }
      Column {
        width: (body.width - 24) / 2; spacing: 5
        Say { text: "Purity"; pt: 12; weight: Font.Medium; color: Theme.fg }
        Flow {
          width: parent.width; spacing: 6
          Repeater {
            model: [["sfw", "SFW"], ["sketchy", "Sketchy"], ["nsfw", "NSFW"]]
            SetTap {
              required property var modelData
              readonly property bool selected: modelData[0] === "sfw" ? Wallhaven.sfw : modelData[0] === "sketchy" ? Wallhaven.sketchy : Wallhaven.nsfw
              pt: 11; pad: 6; tone: "tonal"; toggle: true; on: selected; text: modelData[1]
              onClicked: Wallhaven.togglePurity(modelData[0])
            }
          }
        }
        Say {
          visible: Wallhaven.nsfw && !Wallhaven.apiKey
          width: parent.width; wrapMode: Text.Wrap
          text: "NSFW needs an API key under Account below"
          pt: 10; color: Theme.bad
        }
      }
    }

    Column {
      width: parent.width; spacing: 5
      Say { text: "Resolution"; pt: 12; weight: Font.Medium; color: Theme.fg }
      Flow {
        width: parent.width; spacing: 6
        Repeater {
          model: [["any", "Any"], ["atleast", "At least"], ["exact", "Exactly"]]
          SetTap {
            required property var modelData
            pt: 11; pad: 6; tone: "tonal"; toggle: true; on: Wallhaven.resMode === modelData[0]; text: modelData[1]
            onClicked: Wallhaven.resMode = modelData[0]
          }
        }
      }
      Column {
        visible: Wallhaven.resMode === "atleast"; width: parent.width; spacing: 6
        Flow {
          width: parent.width; spacing: 6
          Repeater {
            model: Wallhaven.minResOptions
            SetTap {
              required property string modelData
              pt: 10; pad: 5; tone: "tonal"; toggle: true; on: Wallhaven.atleast.trim().toLowerCase() === modelData
              text: modelData.replace("x", " × ")
              onClicked: { Wallhaven.atleast = modelData; minField.input.text = modelData }
            }
          }
        }
        RowLayout {
          width: parent.width; spacing: 8
          SetInput {
            id: minField
            Layout.preferredWidth: Math.min(220, parent.width * 0.55)
            icon: "aspect_ratio"; hint: "Or type 1920x1080"
            onAccepted: (t) => Wallhaven.atleast = t
            onReturned: root.applied()
          }
          Say { Layout.fillWidth: true; wrapMode: Text.Wrap; text: "Minimum width × height"; pt: 10; color: Theme.dim }
        }
      }
      Column {
        visible: Wallhaven.resMode === "exact"; width: parent.width; spacing: 6
        Flow {
          width: parent.width; spacing: 6
          Repeater {
            model: Wallhaven.exactResOptions
            SetTap {
              required property string modelData
              pt: 10; pad: 5; tone: "tonal"; toggle: true; on: Wallhaven.hasResolution(modelData)
              text: modelData.replace("x", " × ")
              onClicked: { Wallhaven.toggleResolution(modelData); exactField.input.text = Wallhaven.resolutions }
            }
          }
        }
        RowLayout {
          width: parent.width; spacing: 8
          SetInput {
            id: exactField
            Layout.preferredWidth: Math.min(300, parent.width * 0.68)
            icon: "photo_size_select_large"; hint: "Or list sizes like 1920x1080, 2560x1440"
            onAccepted: (t) => Wallhaven.resolutions = t
            onReturned: root.applied()
          }
          Say { Layout.fillWidth: true; wrapMode: Text.Wrap; text: "Exact sizes, separated by commas"; pt: 10; color: Theme.dim }
        }
      }
    }

    Column {
      width: parent.width; spacing: 5
      Say { text: "Aspect ratio"; pt: 12; weight: Font.Medium; color: Theme.fg }
      Flow {
        width: parent.width; spacing: 6
        Repeater {
          model: Wallhaven.ratioOptions
          SetTap {
            required property var modelData
            pt: 10; pad: 5; tone: "tonal"; toggle: true; on: Wallhaven.hasRatio(modelData[0]); text: modelData[1]
            onClicked: { Wallhaven.toggleRatio(modelData[0]); ratioField.input.text = Wallhaven.ratios }
          }
        }
      }
      RowLayout {
        width: parent.width; spacing: 8
        SetInput {
          id: ratioField
          Layout.preferredWidth: Math.min(240, parent.width * 0.6)
          icon: "crop"; hint: "Or type ratios like 16x9, 16x10"
          onAccepted: (t) => Wallhaven.ratios = t
          onReturned: root.applied()
        }
        Say { Layout.fillWidth: true; wrapMode: Text.Wrap; text: "Ratios or landscape, portrait"; pt: 10; color: Theme.dim }
      }
    }

    Column {
      width: parent.width; spacing: 5
      Say { text: "Colour"; pt: 12; weight: Font.Medium; color: Theme.fg }
      Flow {
        width: parent.width; spacing: 6
        SetTap { pt: 11; pad: 6; tone: "tonal"; toggle: true; on: !Wallhaven.colors; text: "Any"; onClicked: Wallhaven.colors = "" }
        Repeater {
          model: Wallhaven.colorOptions
          Rectangle {
            id: swatch
            required property string modelData
            readonly property bool picked: Wallhaven.colors === modelData
            width: 32; height: 32; radius: 9
            color: "#" + modelData
            border.width: picked ? 3 : 1
            border.color: picked ? Theme.accent : Theme.tint(Theme.fg, 0.35)
            activeFocusOnTab: true
            Accessible.role: Accessible.RadioButton
            Accessible.name: "Colour " + modelData
            Accessible.checked: picked
            Keys.onReturnPressed: Wallhaven.setColor(modelData)
            Keys.onSpacePressed: Wallhaven.setColor(modelData)
            Rectangle { anchors.fill: parent; anchors.margins: -4; radius: parent.radius + 4; color: "transparent"; border.width: 2; border.color: Theme.accent; visible: swatch.activeFocus }
            Icon { anchors.centerIn: parent; visible: swatch.picked; name: "check"; on: true; size: 18; color: root.inkFor(swatch.modelData) }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Wallhaven.setColor(swatch.modelData) }
          }
        }
      }
    }

    Row {
      width: parent.width; spacing: 24
      Column {
        width: (body.width - 24) / 2; spacing: 5
        Say { text: "Sort by"; pt: 12; weight: Font.Medium; color: Theme.fg }
        Flow {
          width: parent.width; spacing: 6
          Repeater {
            model: Wallhaven.sortOptions
            SetTap {
              required property var modelData
              pt: 10; pad: 6; tone: "tonal"; toggle: true; on: Wallhaven.sorting === modelData[0]; text: modelData[1]
              onClicked: Wallhaven.sorting = modelData[0]
            }
          }
        }
      }
      Column {
        width: (body.width - 24) / 2; spacing: 5
        Say { text: "Order"; pt: 12; weight: Font.Medium; color: Theme.fg }
        Flow {
          width: parent.width; spacing: 6
          Repeater {
            model: [["desc", "Descending"], ["asc", "Ascending"]]
            SetTap {
              required property var modelData
              pt: 10; pad: 6; tone: "tonal"; toggle: true; on: Wallhaven.order === modelData[0]; text: modelData[1]
              onClicked: Wallhaven.order = modelData[0]
            }
          }
        }
      }
    }

    Column {
      visible: Wallhaven.effectiveSort === "toplist"; width: parent.width; spacing: 5
      Say { text: "Toplist range"; pt: 12; weight: Font.Medium; color: Theme.fg }
      Flow {
        width: parent.width; spacing: 6
        Repeater {
          model: Wallhaven.topRanges
          SetTap {
            required property var modelData
            pt: 10; pad: 6; tone: "tonal"; toggle: true; on: Wallhaven.topRange === modelData[0]; text: modelData[1]
            onClicked: Wallhaven.topRange = modelData[0]
          }
        }
      }
    }

    Column {
      visible: Wallhaven.effectiveSort === "random"; width: parent.width; spacing: 5
      Say { text: "Random seed"; pt: 12; weight: Font.Medium; color: Theme.fg }
      RowLayout {
        width: parent.width; spacing: 8
        SetInput {
          id: seedField
          Layout.preferredWidth: Math.min(200, parent.width * 0.5)
          icon: "casino"; hint: "6 letters or numbers, optional"
          onAccepted: (t) => Wallhaven.seed = t
          onReturned: root.applied()
        }
        Say { Layout.fillWidth: true; wrapMode: Text.Wrap; text: "Leave empty for a fresh order; the same seed repeats it"; pt: 10; color: Theme.dim }
      }
    }

    Column {
      width: parent.width; spacing: 5
      Say { text: "Account"; pt: 12; weight: Font.Medium; color: Theme.fg }
      RowLayout {
        width: parent.width; spacing: 8
        SetInput {
          id: keyField
          Layout.fillWidth: true; Layout.maximumWidth: 330
          icon: "key"; secret: true; hint: "Wallhaven API key (for NSFW and your settings)"
          onAccepted: (t) => Wallhaven.saveKey(t)
        }
        SetTap {
          pt: 11; pad: 7; size: 18; icon: "save"; text: "Save key"
          onClicked: { Wallhaven.saveKey(keyField.text); keyField.input.text = Wallhaven.apiKey }
        }
      }
      Say {
        width: parent.width; wrapMode: Text.Wrap
        text: Wallhaven.keyNote ? Wallhaven.keyNote
          : Wallhaven.apiKey ? "Saved in ~/.config/akari/wallhaven.key"
          : "Optional; stored only in ~/.config/akari/wallhaven.key"
        pt: 10; color: Wallhaven.keyNote ? Theme.bad : Theme.dim
      }
    }
  }
}
