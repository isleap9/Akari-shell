import QtQuick
import QtQuick.Layouts
import qs.core
import qs.services
import qs.ui
import "HavenFields.js" as HavenFields

// The Wallhaven filter sections shared by the frame panel and Settings, using each one's controls.
Column {
  id: root
  property bool settings: false
  signal applied()
  readonly property real gap: settings ? 24 : 28
  spacing: 14

  function refresh() {
    const f = HavenFields.read(Wallhaven)
    minField.setText(f.min)
    exactField.setText(f.exact)
    ratioField.setText(f.ratio)
    seedField.setText(f.seed)
    keyField.setText(f.key)
  }
  function sync() {
    HavenFields.write(Wallhaven, { min: minField.text, exact: exactField.text, ratio: ratioField.text, seed: seedField.text })
  }
  Component.onCompleted: refresh()

  Row {
    width: parent.width; spacing: root.gap
    Column {
      width: (root.width - root.gap) / 2; spacing: 5
      Say { text: "Categories"; pt: 12; weight: Font.Medium; color: Theme.fg }
      Flow {
        width: parent.width; spacing: 6
        Repeater {
          model: [["general", "General"], ["anime", "Anime"], ["people", "People"]]
          HavenButton {
            required property var modelData
            readonly property bool selected: modelData[0] === "general" ? Wallhaven.general : modelData[0] === "anime" ? Wallhaven.anime : Wallhaven.people
            settings: root.settings
            h: 32; pt: 11; pad: 6; tonal: true; toggle: true
            text: modelData[1]; on: selected
            onClicked: Wallhaven.toggleCategory(modelData[0])
          }
        }
      }
    }
    Column {
      width: (root.width - root.gap) / 2; spacing: 5
      Say { text: "Purity"; pt: 12; weight: Font.Medium; color: Theme.fg }
      Flow {
        width: parent.width; spacing: 6
        Repeater {
          model: [["sfw", "SFW"], ["sketchy", "Sketchy"], ["nsfw", "NSFW"]]
          HavenButton {
            required property var modelData
            readonly property bool selected: modelData[0] === "sfw" ? Wallhaven.sfw : modelData[0] === "sketchy" ? Wallhaven.sketchy : Wallhaven.nsfw
            settings: root.settings
            h: 32; pt: 11; pad: 6; tonal: true; toggle: true
            text: modelData[1]; on: selected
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
        HavenButton {
          required property var modelData
          settings: root.settings
          h: 32; pt: 11; pad: 6; tonal: true; toggle: true
          text: modelData[1]; on: Wallhaven.resMode === modelData[0]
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
          HavenButton {
            required property string modelData
            settings: root.settings
            h: 30; pt: 10; pad: 5; tonal: true; toggle: true
            text: modelData.replace("x", " × "); on: Wallhaven.atleast.trim().toLowerCase() === modelData
            onClicked: { Wallhaven.atleast = modelData; minField.setText(modelData) }
          }
        }
      }
      RowLayout {
        width: parent.width; spacing: 8
        HavenInput {
          id: minField
          settings: root.settings
          Layout.preferredWidth: root.settings ? Math.min(220, root.width * 0.55) : 210
          icon: "aspect_ratio"; hint: "Or type 1920x1080"
          onEdited: (t) => Wallhaven.atleast = t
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
          HavenButton {
            required property string modelData
            settings: root.settings
            h: 30; pt: 10; pad: 5; tonal: true; toggle: true
            text: modelData.replace("x", " × "); on: Wallhaven.hasResolution(modelData)
            onClicked: { Wallhaven.toggleResolution(modelData); exactField.setText(Wallhaven.resolutions) }
          }
        }
      }
      RowLayout {
        width: parent.width; spacing: 8
        HavenInput {
          id: exactField
          settings: root.settings
          Layout.preferredWidth: root.settings ? Math.min(300, root.width * 0.68) : 340
          icon: "photo_size_select_large"; hint: "Or list sizes like 1920x1080, 2560x1440"
          onEdited: (t) => Wallhaven.resolutions = t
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
        HavenButton {
          required property var modelData
          settings: root.settings
          h: 30; pt: 10; pad: 5; tonal: true; toggle: true
          text: modelData[1]; on: Wallhaven.hasRatio(modelData[0])
          onClicked: { Wallhaven.toggleRatio(modelData[0]); ratioField.setText(Wallhaven.ratios) }
        }
      }
    }
    RowLayout {
      width: parent.width; spacing: 8
      HavenInput {
        id: ratioField
        settings: root.settings
        Layout.preferredWidth: root.settings ? Math.min(240, root.width * 0.6) : 260
        icon: "crop"; hint: "Or type ratios like 16x9, 16x10"
        onEdited: (t) => Wallhaven.ratios = t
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
      HavenButton {
        settings: root.settings
        h: 32; pt: 11; pad: 6; tonal: true; toggle: true
        text: "Any"; on: !Wallhaven.colors
        onClicked: Wallhaven.colors = ""
      }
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
          Icon { anchors.centerIn: parent; visible: swatch.picked; name: "check"; on: true; size: 18; color: HavenFields.inkFor(swatch.modelData) }
          MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Wallhaven.setColor(swatch.modelData) }
        }
      }
    }
  }

  Row {
    width: parent.width; spacing: root.gap
    Column {
      width: (root.width - root.gap) / 2; spacing: 5
      Say { text: "Sort by"; pt: 12; weight: Font.Medium; color: Theme.fg }
      Flow {
        width: parent.width; spacing: 6
        Repeater {
          model: Wallhaven.sortOptions
          HavenButton {
            required property var modelData
            settings: root.settings
            h: 32; pt: 10; pad: 6; tonal: true; toggle: true
            text: modelData[1]; on: Wallhaven.sorting === modelData[0]
            onClicked: Wallhaven.sorting = modelData[0]
          }
        }
      }
    }
    Column {
      width: (root.width - root.gap) / 2; spacing: 5
      Say { text: "Order"; pt: 12; weight: Font.Medium; color: Theme.fg }
      Flow {
        width: parent.width; spacing: 6
        Repeater {
          model: [["desc", "Descending"], ["asc", "Ascending"]]
          HavenButton {
            required property var modelData
            settings: root.settings
            h: 32; pt: 10; pad: 6; tonal: true; toggle: true
            text: modelData[1]; on: Wallhaven.order === modelData[0]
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
        HavenButton {
          required property var modelData
          settings: root.settings
          h: 32; pt: 10; pad: 6; tonal: true; toggle: true
          text: modelData[1]; on: Wallhaven.topRange === modelData[0]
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
      HavenInput {
        id: seedField
        settings: root.settings
        Layout.preferredWidth: root.settings ? Math.min(200, root.width * 0.5) : 220
        icon: "casino"; hint: "6 letters or numbers, optional"
        onEdited: (t) => Wallhaven.seed = t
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
      HavenInput {
        id: keyField
        settings: root.settings
        Layout.preferredWidth: root.settings ? -1 : 330
        Layout.fillWidth: root.settings
        Layout.maximumWidth: 330
        icon: "key"; secret: true; hint: "Wallhaven API key (for NSFW and your settings)"
        onAccepted: (t) => Wallhaven.saveKey(t)
      }
      HavenButton {
        settings: root.settings
        h: 34; pt: 11; pad: 7; size: 18
        icon: "save"; text: "Save key"
        onClicked: { Wallhaven.saveKey(keyField.text); keyField.setText(Wallhaven.apiKey) }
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

  Connections { target: Wallhaven; function onAtleastChanged() { if (!minField.inputActiveFocus) minField.setText(Wallhaven.atleast) } }
  Connections { target: Wallhaven; function onResolutionsChanged() { if (!exactField.inputActiveFocus) exactField.setText(Wallhaven.resolutions) } }
  Connections { target: Wallhaven; function onRatiosChanged() { if (!ratioField.inputActiveFocus) ratioField.setText(Wallhaven.ratios) } }
  Connections { target: Wallhaven; function onSeedChanged() { if (!seedField.inputActiveFocus) seedField.setText(Wallhaven.seed) } }
  Connections { target: Wallhaven; function onApiKeyChanged() { if (!keyField.inputActiveFocus) keyField.setText(Wallhaven.apiKey) } }
}
