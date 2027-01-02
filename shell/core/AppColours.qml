pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The shell's colours for VS Code and Spotify. AppFiles calls write() whenever they change, and paint.sh hands them over.
Singleton {
  id: root
  readonly property string dir: Cfg.dir + "/apps"
  function run(what) { Quickshell.execDetached(["bash", Quickshell.shellDir + "/core/paint.sh", what]) }
  FileView { id: code; printErrors: false; onSaved: root.run("code") }
  FileView { id: spotify; printErrors: false; onSaved: if (Cfg.o.theme.spotify) root.run("spotify") }
  Connections { target: Cfg; function onChanged(key) { if (key && key !== "theme.spotify") return; if (!Cfg.o.theme.spotify) root.run("spotify-off"); else if (key) root.write(Theme.all, Theme.dark) } }

  function write(c, dark) {
    code.path = dir + "/code.json"; code.setText(JSON.stringify(vscode(c, dark), null, 1) + "\n")
    if (!Cfg.o.theme.spotify) return
    spotify.path = dir + "/spotify.ini"; spotify.setText(spice(c))
  }
  function spice(c) {
    const s = {
      text: c.onSurface, subtext: c.onSurfaceVariant, main: c.surface, "main-elevated": c.surfaceContainer,
      highlight: c.surfaceContainer, "highlight-elevated": c.surfaceContainerHigh, sidebar: c.surfaceContainerLowest, player: c.surfaceContainerLow,
      card: c.surfaceContainerHigh, shadow: c.surfaceDim, "selected-row": c.onSurface, button: c.primary, "button-active": c.primary,
      "button-disabled": c.outline, "tab-active": c.surfaceContainerHighest, notification: c.secondaryContainer, "notification-error": c.error, misc: c.outline
    }
    return "[Akari]\n" + Object.keys(s).map((k) => k + " = " + String(s[k]).slice(1, 7)).join("\n") + "\n"
  }
  function vscode(c, dark) {
    const a = (col, alpha) => String(col).slice(0, 7) + alpha
    const colors = {
      foreground: c.onSurface, descriptionForeground: c.onSurfaceVariant, disabledForeground: c.outline, errorForeground: c.error, focusBorder: a(c.primary, "99"),
      "icon.foreground": c.onSurfaceVariant, "selection.background": c.primaryContainer, "widget.shadow": "#00000040", "sash.hoverBorder": c.primary,
      "textLink.foreground": c.primary, "textLink.activeForeground": c.primary, "textCodeBlock.background": c.surfaceContainerHigh, "textPreformat.foreground": c.tertiary,
      "textPreformat.background": c.surfaceContainerHigh, "textBlockQuote.background": c.surfaceContainer, "textBlockQuote.border": c.outlineVariant,
      "button.background": c.primary, "button.foreground": c.onPrimary, "button.hoverBackground": a(c.primary, "e0"), "button.border": "#00000000",
      "button.secondaryBackground": c.secondaryContainer, "button.secondaryForeground": c.onSecondaryContainer, "button.secondaryHoverBackground": a(c.secondaryContainer, "d0"),
      "checkbox.background": c.surfaceContainerHighest, "checkbox.foreground": c.primary, "checkbox.border": c.outline,
      "dropdown.background": c.surfaceContainerHigh, "dropdown.foreground": c.onSurface, "dropdown.border": c.outlineVariant, "dropdown.listBackground": c.surfaceContainerHigh,
      "input.background": c.surfaceContainerHigh, "input.foreground": c.onSurface, "input.border": c.outlineVariant, "input.placeholderForeground": c.outline,
      "inputOption.activeBackground": c.primaryContainer, "inputOption.activeForeground": c.onPrimaryContainer, "inputOption.activeBorder": "#00000000",
      "inputValidation.errorBackground": c.errorContainer, "inputValidation.errorForeground": c.onErrorContainer, "inputValidation.errorBorder": c.error,
      "scrollbar.shadow": "#00000000", "scrollbarSlider.background": a(c.onSurfaceVariant, "30"), "scrollbarSlider.hoverBackground": a(c.onSurfaceVariant, "50"), "scrollbarSlider.activeBackground": a(c.primary, "80"),
      "badge.background": c.primary, "badge.foreground": c.onPrimary, "progressBar.background": c.primary,
      "list.activeSelectionBackground": c.secondaryContainer, "list.activeSelectionForeground": c.onSecondaryContainer, "list.activeSelectionIconForeground": c.onSecondaryContainer,
      "list.inactiveSelectionBackground": c.surfaceContainerHigh, "list.inactiveSelectionForeground": c.onSurface, "list.hoverBackground": a(c.onSurface, "12"), "list.hoverForeground": c.onSurface,
      "list.focusOutline": a(c.primary, "99"), "list.highlightForeground": c.primary, "list.focusHighlightForeground": c.primary, "list.errorForeground": c.error, "list.warningForeground": c.warning,
      "tree.indentGuidesStroke": c.outlineVariant,
      "activityBar.background": c.surfaceContainerLowest, "activityBar.foreground": c.primary, "activityBar.inactiveForeground": c.onSurfaceVariant, "activityBar.border": "#00000000", "activityBar.activeBorder": c.primary,
      "activityBarBadge.background": c.primary, "activityBarBadge.foreground": c.onPrimary, "activityBarTop.foreground": c.primary, "activityBarTop.inactiveForeground": c.onSurfaceVariant, "activityBarTop.activeBorder": c.primary,
      "sideBar.background": c.surfaceContainerLow, "sideBar.foreground": c.onSurface, "sideBar.border": "#00000000", "sideBarTitle.foreground": c.onSurfaceVariant,
      "sideBarSectionHeader.background": c.surfaceContainerLow, "sideBarSectionHeader.foreground": c.onSurface, "sideBarSectionHeader.border": a(c.outlineVariant, "80"),
      "editorGroup.border": c.outlineVariant, "editorGroup.dropBackground": a(c.primary, "30"), "editorGroupHeader.tabsBackground": c.surfaceContainerLow, "editorGroupHeader.tabsBorder": "#00000000", "editorGroupHeader.noTabsBackground": c.surface,
      "tab.activeBackground": c.surface, "tab.activeForeground": c.onSurface, "tab.activeBorderTop": c.primary, "tab.activeBorder": "#00000000", "tab.border": "#00000000", "tab.inactiveBackground": c.surfaceContainerLow,
      "tab.inactiveForeground": c.onSurfaceVariant, "tab.hoverBackground": c.surfaceContainerHigh, "tab.unfocusedActiveBorderTop": c.outline, "tab.selectedBorderTop": c.primary,
      "editor.background": c.surface, "editor.foreground": c.onSurface, "editorLineNumber.foreground": c.outline, "editorLineNumber.activeForeground": c.primary, "editorCursor.foreground": c.primary,
      "editor.selectionBackground": a(c.primary, "40"), "editor.inactiveSelectionBackground": a(c.primary, "22"), "editor.selectionHighlightBackground": a(c.primary, "22"),
      "editor.wordHighlightBackground": a(c.tertiary, "25"), "editor.wordHighlightStrongBackground": a(c.tertiary, "35"), "editor.findMatchBackground": a(c.tertiary, "70"), "editor.findMatchHighlightBackground": a(c.tertiary, "35"),
      "editor.lineHighlightBackground": a(c.onSurface, "0a"), "editor.lineHighlightBorder": "#00000000", "editorLink.activeForeground": c.primary, "editorWhitespace.foreground": a(c.outline, "60"),
      "editorIndentGuide.background1": a(c.outlineVariant, "80"), "editorIndentGuide.activeBackground1": c.outline, "editorRuler.foreground": c.outlineVariant, "editorCodeLens.foreground": c.outline,
      "editorBracketMatch.background": a(c.primary, "28"), "editorBracketMatch.border": a(c.primary, "80"), "editorInlayHint.background": a(c.surfaceContainerHigh, "c0"), "editorInlayHint.foreground": c.onSurfaceVariant,
      "editorBracketHighlight.foreground1": c.blue, "editorBracketHighlight.foreground2": c.mauve, "editorBracketHighlight.foreground3": c.peach,
      "editorError.foreground": c.error, "editorWarning.foreground": c.warning, "editorInfo.foreground": c.blue, "editorGhostText.foreground": c.outline,
      "editorGutter.addedBackground": c.green, "editorGutter.modifiedBackground": c.blue, "editorGutter.deletedBackground": c.red, "editorOverviewRuler.border": "#00000000",
      "editorWidget.background": c.surfaceContainer, "editorWidget.foreground": c.onSurface, "editorWidget.border": c.outlineVariant, "editorHoverWidget.background": c.surfaceContainer, "editorHoverWidget.border": c.outlineVariant,
      "editorSuggestWidget.background": c.surfaceContainer, "editorSuggestWidget.border": c.outlineVariant, "editorSuggestWidget.selectedBackground": c.secondaryContainer, "editorSuggestWidget.selectedForeground": c.onSecondaryContainer, "editorSuggestWidget.highlightForeground": c.primary,
      "editorStickyScroll.background": c.surface, "editorStickyScrollHover.background": c.surfaceContainerHigh, "diffEditor.insertedTextBackground": a(c.green, "28"), "diffEditor.removedTextBackground": a(c.red, "28"),
      "peekView.border": c.primary, "peekViewEditor.background": c.surfaceContainerLow, "peekViewResult.background": c.surfaceContainer, "peekViewTitle.background": c.surfaceContainer, "peekViewTitleLabel.foreground": c.onSurface,
      "panel.background": c.surfaceContainerLow, "panel.border": c.outlineVariant, "panelTitle.activeForeground": c.onSurface, "panelTitle.activeBorder": c.primary, "panelTitle.inactiveForeground": c.onSurfaceVariant,
      "statusBar.background": c.surfaceContainerLowest, "statusBar.foreground": c.onSurfaceVariant, "statusBar.border": "#00000000", "statusBar.noFolderBackground": c.surfaceContainerLowest, "statusBar.debuggingBackground": c.tertiaryContainer, "statusBar.debuggingForeground": c.onTertiaryContainer,
      "statusBarItem.remoteBackground": c.primary, "statusBarItem.remoteForeground": c.onPrimary, "statusBarItem.hoverBackground": a(c.onSurface, "14"), "statusBarItem.errorBackground": c.errorContainer, "statusBarItem.errorForeground": c.onErrorContainer,
      "titleBar.activeBackground": c.surfaceContainerLowest, "titleBar.activeForeground": c.onSurface, "titleBar.inactiveBackground": c.surfaceContainerLowest, "titleBar.inactiveForeground": c.onSurfaceVariant, "titleBar.border": "#00000000",
      "commandCenter.background": c.surfaceContainer, "commandCenter.foreground": c.onSurfaceVariant, "commandCenter.border": c.outlineVariant, "commandCenter.activeBackground": c.surfaceContainerHigh,
      "menu.background": c.surfaceContainer, "menu.foreground": c.onSurface, "menu.selectionBackground": c.secondaryContainer, "menu.selectionForeground": c.onSecondaryContainer, "menu.separatorBackground": c.outlineVariant, "menu.border": c.outlineVariant,
      "menubar.selectionBackground": a(c.onSurface, "14"), "menubar.selectionForeground": c.onSurface,
      "notifications.background": c.surfaceContainerHigh, "notifications.foreground": c.onSurface, "notifications.border": c.outlineVariant, "notificationCenterHeader.background": c.surfaceContainerHigh,
      "quickInput.background": c.surfaceContainer, "quickInput.foreground": c.onSurface, "quickInputList.focusBackground": c.secondaryContainer, "quickInputList.focusForeground": c.onSecondaryContainer, "pickerGroup.foreground": c.primary, "pickerGroup.border": c.outlineVariant,
      "keybindingLabel.background": c.surfaceContainerHighest, "keybindingLabel.foreground": c.onSurface, "keybindingLabel.border": c.outlineVariant, "keybindingLabel.bottomBorder": c.outlineVariant,
      "settings.headerForeground": c.onSurface, "settings.modifiedItemIndicator": c.primary, "welcomePage.tileBackground": c.surfaceContainer, "welcomePage.tileHoverBackground": c.surfaceContainerHigh, "welcomePage.progress.foreground": c.primary,
      "breadcrumb.foreground": c.onSurfaceVariant, "breadcrumb.focusForeground": c.onSurface, "breadcrumb.activeSelectionForeground": c.primary, "breadcrumbPicker.background": c.surfaceContainer,
      "gitDecoration.addedResourceForeground": c.green, "gitDecoration.untrackedResourceForeground": c.green, "gitDecoration.modifiedResourceForeground": c.yellow, "gitDecoration.deletedResourceForeground": c.red, "gitDecoration.ignoredResourceForeground": c.outline, "gitDecoration.conflictingResourceForeground": c.peach,
      "terminal.background": c.surfaceContainerLow, "terminal.foreground": c.onSurface, "terminalCursor.foreground": c.primary, "terminal.selectionBackground": a(c.primary, "40")
    }
    const names = ["Black", "Red", "Green", "Yellow", "Blue", "Magenta", "Cyan", "White"]
    names.forEach((n, i) => { colors["terminal.ansi" + n] = c["term" + i]; colors["terminal.ansiBright" + n] = c["term" + (i + 8)] })
    for (const k in colors) colors[k] = String(colors[k])
    const t = (scope, col, style) => ({ scope: scope, settings: Object.assign({ foreground: String(col) }, style ? { fontStyle: style } : {}) })
    return {
      "$schema": "vscode://schemas/color-theme", name: "Akari", type: dark ? "dark" : "light", semanticHighlighting: true, colors: colors,
      tokenColors: [
        t(["comment", "punctuation.definition.comment", "string.quoted.docstring"], c.outline, "italic"),
        t(["string", "constant.other.symbol", "markup.inline.raw", "markup.fenced_code"], c.green),
        t(["constant.character.escape", "string.regexp"], c.teal),
        t(["constant.numeric", "constant.language", "constant.character", "support.constant", "keyword.other.unit"], c.peach),
        t(["keyword", "storage", "keyword.control", "variable.language"], c.mauve),
        t(["keyword.operator", "punctuation", "meta.brace"], c.onSurfaceVariant),
        t(["entity.name.function", "support.function", "meta.function-call.generic"], c.blue),
        t(["entity.name.type", "entity.name.class", "entity.name.namespace", "support.type", "support.class", "entity.other.inherited-class"], c.yellow),
        t(["variable", "meta.definition.variable"], c.onSurface),
        t(["variable.parameter"], c.maroon),
        t(["variable.other.property", "variable.other.object.property", "support.type.property-name", "meta.object-literal.key"], c.lavender),
        t(["entity.name.tag", "punctuation.definition.tag"], c.mauve),
        t(["entity.other.attribute-name"], c.sky),
        t(["entity.name.function.decorator", "meta.decorator", "meta.preprocessor"], c.peach),
        t(["markup.heading", "entity.name.section"], c.primary, "bold"), t(["markup.bold"], c.onSurface, "bold"), t(["markup.italic"], c.onSurface, "italic"), t(["markup.underline.link"], c.tertiary),
        t(["markup.inserted"], c.green), t(["markup.deleted"], c.red), t(["markup.changed"], c.yellow), t(["invalid"], c.error)
      ]
    }
  }
}
