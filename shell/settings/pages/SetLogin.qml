import QtQuick
import qs.core
import qs.settings.pieces
// Settings > Lock and login: the login screen's state and a preview.
SetRow {
  id: root
  first: true
  title: "SDDM"; icon: "login"; hint: Sys.login ? "Follows your colours and wallpaper" : "Not set up yet. Run install.sh from the repo"
  SetTap { visible: Sys.login; tone: "tonal"; text: "Preview"; onClicked: Sys.sh("sddm-greeter-qt6 --test-mode --theme /usr/share/sddm/themes/akari") }
}
