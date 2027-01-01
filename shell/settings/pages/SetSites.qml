import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.core
import qs.services
import qs.settings.pieces
import qs.ui
// Settings > Apps: websites that open in a window of their own. Click one to see what it can do.
ColumnLayout {
  id: root
  spacing: 2
  signal go(string id)
  property string open: ""             // the id of the one that is unfolded
  readonly property bool warned: Web.usual !== "" && Web.browsers.length > 0 && !Web.able
  function told(s) {
    const out = [s.url.replace(/^https?:\/\//, "").replace(/\/$/, "")], key = Web.keyOf(s.id)
    if (key) out.push(key)
    if (!Web.has(s.browser)) out.push(Web.called(s.browser) + " isn't installed")
    return out.join("  ·  ")
  }
  Component.onCompleted: Web.look()
  SetRow {
    visible: Sys.browsersKnown && !Web.browsers.length; first: true; last: true; icon: "error"; tint: Theme.bad
    title: "None of your browsers can do this"; hint: "It takes Chrome, Chromium, Brave, Edge, Vivaldi or Helium. Firefox keeps its address bar. Chrome is in Akari Hello"
  }
  SetRow {
    visible: root.warned; Layout.bottomMargin: 12; first: true; last: true; icon: "info"
    title: Web.called(Web.standard) + ", your default browser, can't do this"
    hint: "It has no window without an address bar, so these open in " + Web.called(Web.best) + ". Links you click elsewhere still open in " + Web.called(Web.standard)
  }
  Repeater {
    model: Web.all.length
    ColumnLayout {
      id: site
      required property int index
      readonly property var s: Web.all[index] ?? ({ id: "", name: "", url: "", icon: "", browser: "", profile: "", picture: "" })
      readonly property bool wide: !!s.id && root.open === s.id
      readonly property bool pinned: Cfg.o.dock.pinned.includes(s.id)
      readonly property bool busy: Web.fetching.includes(s.id)
      property string wrong: ""        // why the last change wasn't taken
      function edit(what) { wrong = Web.wrong(Object.assign({}, s, what)); if (!wrong) Web.edit(s.id, what) }
      onWideChanged: wrong = ""
      spacing: 2
      SetRow {
        first: site.index === 0; app: site.s.icon; title: site.s.name; hint: site.wrong || root.told(site.s); bad: !!site.wrong
        tap: true; onClicked: root.open = site.wide ? "" : site.s.id
        Accessible.role: Accessible.Button
        SetTap { icon: "open_in_new"; label: "Open " + site.s.name; tone: "text"; pad: 4; toggle: true; onClicked: Web.open(site.s.id) }
        SetTap { icon: "delete"; label: "Remove " + site.s.name; tone: "text"; ink: Theme.bad; pad: 4; toggle: true; onClicked: Web.remove(site.s.id) }
        Icon { name: site.wide ? "expand_less" : "expand_more"; size: 24; color: Theme.dim }
      }
      SetText { visible: site.wide; title: "Name"; value: site.s.name; onEdited: (t) => site.edit({ name: t }) }
      SetText { visible: site.wide; title: "Address"; value: site.s.url; onEdited: (t) => site.edit({ url: t }) }
      SetText {
        visible: site.wide; title: "Icon"; browse: true; value: site.s.picture; placeholder: "From the site"
        bad: !site.busy && Web.bare.includes(site.s.id)
        hint: site.busy ? "Looking for it…" : bad ? site.s.picture ? "That picture can't be read" : "The site has none that can be used. Choose a picture" : site.s.picture ? "Empty takes the one of the site" : ""
        onEdited: (t) => site.edit({ picture: t.trim() })
        SetTap { visible: !site.s.picture; enabled: !site.busy; icon: "refresh"; label: "Get the icon from the site again"; tone: "text"; pad: 4; toggle: true; onClicked: Web.dress(site.s.id) }
      }
      SetText { visible: site.wide; title: "Shortcut"; value: Web.keyOf(site.s.id); placeholder: "SUPER + Y"; bad: Web.clash(site.s.id); hint: bad ? "Used twice" : "It is in your keybinds as well"; onEdited: (t) => Web.setKey(site.s.id, t) }
      SetFlip { visible: site.wide; title: "Keep it in the dock"; on: site.pinned; onToggled: Cfg.set("dock.pinned", site.pinned ? Cfg.o.dock.pinned.filter((x) => x !== site.s.id) : Cfg.o.dock.pinned.concat([site.s.id])) }
      SetPick { visible: site.wide && (Web.browsers.length > 1 || !Web.has(site.s.browser)); title: "Opens in"; hint: "Each browser has its own logins"; options: Web.browsers; empty: "Not installed"; value: site.s.browser; onPicked: (v) => site.edit({ browser: v, profile: "" }) }
      SetPick { visible: site.wide && Web.profiles(site.s.browser).length > 1; title: "Profile"; hint: "Whose logins it uses"; options: Web.profiles(site.s.browser); value: site.s.profile; onPicked: (v) => site.edit({ profile: v }) }
      SetLink { visible: site.wide; title: "Rules per app"; hint: "Let it float, or open on a certain workspace"; onClicked: root.go("appRules") }
    }
  }
  SetPop {
    id: more
    visible: Web.browsers.length > 0
    first: !Web.all.length; last: true; icon: "add"; title: "Add a website"; hint: "It shows up in the launcher, like any other app"; tall: 208
    body: FocusScope {
      id: form
      focus: true
      property string wrong: ""
      function done() {
        const s = { id: "", name: name.text, url: url.text }
        wrong = Web.wrong(s)
        if (wrong) return
        root.open = Web.add(name.text, url.text); more.close()
      }
      onActiveFocusChanged: if (activeFocus && !name.input.activeFocus && !url.input.activeFocus && !ok.activeFocus) name.input.forceActiveFocus()
      ColumnLayout {
        anchors { fill: parent; margins: 8 }
        spacing: 8
        SetInput { id: name; Layout.fillWidth: true; name: "Name"; hint: "Name"; icon: "label"; onReturned: url.input.forceActiveFocus() }
        SetInput { id: url; Layout.fillWidth: true; name: "Address"; hint: "Address"; icon: "link"; onReturned: form.done() }
        Say { Layout.fillWidth: true; Layout.fillHeight: true; Layout.leftMargin: 4; text: form.wrong || "Removing it later leaves your login in the browser"; color: form.wrong ? Theme.bad : Theme.secondInk; pt: 11; wrapMode: Text.Wrap }
        SetTap { id: ok; Layout.alignment: Qt.AlignRight; icon: "add"; text: "Add"; onClicked: form.done() }
      }
    }
  }
}
