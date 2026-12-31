import QtQuick
import QtQuick.Layouts

// Every search option Wallhaven's API takes, for the wallpaper switcher's Wallhaven view.
Item {
  id: root
  signal applied()
  function inkFor(hex) {
    const r = parseInt(hex.slice(0, 2), 16), g = parseInt(hex.slice(2, 4), 16), b = parseInt(hex.slice(4, 6), 16)
    return (r * 299 + g * 587 + b * 114) / 1000 > 150 ? "#000000" : "#ffffff"
  }
  function loadFields() {
    minField.text = Wallhaven.atleast
    exactField.text = Wallhaven.resolutions
    ratioField.text = Wallhaven.ratios
    seedField.text = Wallhaven.seed
    keyField.text = Wallhaven.apiKey
  }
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

      Column {
        id: body
        width: flick.width - 14
        spacing: 14

        Row {
          width: parent.width; spacing: 28
          Column {
            width: (body.width - 28) / 2; spacing: 5
            Say { text: "Categories"; pt: 12; weight: Font.Medium; color: Theme.fg }
            Flow {
              width: parent.width; spacing: 6
              Repeater {
                model: [["general", "General"], ["anime", "Anime"], ["people", "People"]]
                Btn {
                  required property var modelData
                  readonly property bool selected: modelData[0] === "general" ? Wallhaven.general : modelData[0] === "anime" ? Wallhaven.anime : Wallhaven.people
                  h: 32; text: modelData[1]; on: selected
                  onClicked: Wallhaven.toggleCategory(modelData[0])
                }
              }
            }
          }
          Column {
            width: (body.width - 28) / 2; spacing: 5
            Say { text: "Purity"; pt: 12; weight: Font.Medium; color: Theme.fg }
            Flow {
              width: parent.width; spacing: 6
              Repeater {
                model: [["sfw", "SFW"], ["sketchy", "Sketchy"], ["nsfw", "NSFW"]]
                Btn {
                  required property var modelData
                  readonly property bool selected: modelData[0] === "sfw" ? Wallhaven.sfw : modelData[0] === "sketchy" ? Wallhaven.sketchy : Wallhaven.nsfw
                  h: 32; text: modelData[1]; on: selected
                  onClicked: Wallhaven.togglePurity(modelData[0])
                }
              }
            }
            Say {
              visible: Wallhaven.nsfw && !Wallhaven.apiKey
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
              Btn {
                required property var modelData
                h: 32; text: modelData[1]; on: Wallhaven.resMode === modelData[0]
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
                Btn {
                  required property string modelData
                  h: 30; text: modelData.replace("x", " × "); on: Wallhaven.atleast.trim().toLowerCase() === modelData
                  onClicked: { Wallhaven.atleast = modelData; minField.text = modelData }
                }
              }
            }
            Row {
              spacing: 8
              Field {
                id: minField
                width: 210; implicitHeight: 34; icon: "aspect_ratio"; hint: "Or type 1920x1080"
                onEdited: (t) => Wallhaven.atleast = t
                Connections { target: Wallhaven; function onAtleastChanged() { if (!minField.input.activeFocus) minField.text = Wallhaven.atleast } }
              }
              Say { anchors.verticalCenter: parent.verticalCenter; text: "Minimum width × height"; pt: 10; color: Theme.dim }
            }
          }
          Column {
            visible: Wallhaven.resMode === "exact"; width: parent.width; spacing: 6
            Flow {
              width: parent.width; spacing: 6
              Repeater {
                model: Wallhaven.exactResOptions
                Btn {
                  required property string modelData
                  h: 30; text: modelData.replace("x", " × "); on: Wallhaven.hasResolution(modelData)
                  onClicked: { Wallhaven.toggleResolution(modelData); exactField.text = Wallhaven.resolutions }
                }
              }
            }
            Row {
              spacing: 8
              Field {
                id: exactField
                width: 340; implicitHeight: 34; icon: "photo_size_select_large"; hint: "Or list sizes like 1920x1080, 2560x1440"
                onEdited: (t) => Wallhaven.resolutions = t
                Connections { target: Wallhaven; function onResolutionsChanged() { if (!exactField.input.activeFocus) exactField.text = Wallhaven.resolutions } }
              }
              Say { anchors.verticalCenter: parent.verticalCenter; text: "Exact sizes, separated by commas"; pt: 10; color: Theme.dim }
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
              Btn {
                required property var modelData
                h: 30; text: modelData[1]; on: Wallhaven.hasRatio(modelData[0])
                onClicked: { Wallhaven.toggleRatio(modelData[0]); ratioField.text = Wallhaven.ratios }
              }
            }
          }
          Row {
            spacing: 8
            Field {
              id: ratioField
              width: 260; implicitHeight: 34; icon: "crop"; hint: "Or type ratios like 16x9, 16x10"
              onEdited: (t) => Wallhaven.ratios = t
              Connections { target: Wallhaven; function onRatiosChanged() { if (!ratioField.input.activeFocus) ratioField.text = Wallhaven.ratios } }
            }
            Say { anchors.verticalCenter: parent.verticalCenter; text: "Ratios or landscape, portrait"; pt: 10; color: Theme.dim }
          }
        }

        Column {
          width: parent.width; spacing: 5
          Say { text: "Colour"; pt: 12; weight: Font.Medium; color: Theme.fg }
          Flow {
            width: parent.width; spacing: 6
            Btn { h: 32; text: "Any"; on: !Wallhaven.colors; onClicked: Wallhaven.colors = "" }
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
          width: parent.width; spacing: 28
          Column {
            width: (body.width - 28) / 2; spacing: 5
            Say { text: "Sort by"; pt: 12; weight: Font.Medium; color: Theme.fg }
            Flow {
              width: parent.width; spacing: 6
              Repeater {
                model: Wallhaven.sortOptions
                Btn {
                  required property var modelData
                  h: 32; text: modelData[1]; on: Wallhaven.sorting === modelData[0]
                  onClicked: Wallhaven.sorting = modelData[0]
                }
              }
            }
          }
          Column {
            width: (body.width - 28) / 2; spacing: 5
            Say { text: "Order"; pt: 12; weight: Font.Medium; color: Theme.fg }
            Flow {
              width: parent.width; spacing: 6
              Repeater {
                model: [["desc", "Descending"], ["asc", "Ascending"]]
                Btn {
                  required property var modelData
                  h: 32; text: modelData[1]; on: Wallhaven.order === modelData[0]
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
              Btn {
                required property var modelData
                h: 32; text: modelData[1]; on: Wallhaven.topRange === modelData[0]
                onClicked: Wallhaven.topRange = modelData[0]
              }
            }
          }
        }

        Column {
          visible: Wallhaven.effectiveSort === "random"; width: parent.width; spacing: 5
          Say { text: "Random seed"; pt: 12; weight: Font.Medium; color: Theme.fg }
          Row {
            spacing: 8
            Field {
              id: seedField
              width: 220; implicitHeight: 34; icon: "casino"; hint: "6 letters or numbers, optional"
              onEdited: (t) => Wallhaven.seed = t
              Connections { target: Wallhaven; function onSeedChanged() { if (!seedField.input.activeFocus) seedField.text = Wallhaven.seed } }
            }
            Say { anchors.verticalCenter: parent.verticalCenter; text: "Leave empty for a fresh order; the same seed repeats it"; pt: 10; color: Theme.dim }
          }
        }

        Column {
          width: parent.width; spacing: 5
          Say { text: "Account"; pt: 12; weight: Font.Medium; color: Theme.fg }
          Row {
            spacing: 8
            Field {
              id: keyField
              width: 330; implicitHeight: 34; icon: "key"; secret: true; hint: "Wallhaven API key (for NSFW and your settings)"
              onAccepted: (t) => Wallhaven.saveKey(t)
              Connections { target: Wallhaven; function onApiKeyChanged() { if (!keyField.input.activeFocus) keyField.text = Wallhaven.apiKey } }
            }
            Btn { h: 34; icon: "save"; text: "Save key"; onClicked: { Wallhaven.saveKey(keyField.text); keyField.text = Wallhaven.apiKey } }
            Say {
              anchors.verticalCenter: parent.verticalCenter
              text: Wallhaven.keyNote ? Wallhaven.keyNote : Wallhaven.apiKey ? "Saved in ~/.config/akari/wallhaven.key" : "Optional; stored only in ~/.config/akari/wallhaven.key"
              pt: 10; color: Wallhaven.keyNote ? Theme.bad : Theme.dim
            }
          }
        }

        Item { width: 1; height: 4 }
      }
    }
  }
}
