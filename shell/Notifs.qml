pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Notifications

Singleton {
  id: root
  readonly property var all: server.trackedNotifications.values
  readonly property int count: all.length
  property var popups: []
  property bool listed: false      // quick settings is open and already shows them
  property string on: ""        // the screen in use when the first popup came; the rest join it there
  function hide(n) { popups = popups.filter((x) => x !== n) }
  function clear() { popups = []; for (const n of all.slice()) n.dismiss() }
  NotificationServer {
    id: server
    keepOnReload: true; actionsSupported: true; bodySupported: true; imageSupported: true; persistenceSupported: true
    onNotification: (n) => {
      n.tracked = true
      const critical = n.urgency === NotificationUrgency.Critical, full = Hyprland.focusedWorkspace?.hasFullscreen ?? false
      if (!critical && (Cfg.o.notif.dnd || Sys.game || (Cfg.o.notif.fullscreen && full))) return
      if (root.listed) return
      if (!root.popups.length) root.on = Hyprland.focusedMonitor?.name ?? ""
      root.popups = [n].concat(root.popups).slice(0, Cfg.o.notif.max)
      n.closed.connect(() => root.hide(n))
    }
  }
}
