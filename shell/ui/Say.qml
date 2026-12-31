import QtQuick
import qs.core
// Text on the frame's panels, sized in points. 12 is the body size; 14, 16, 22 and 28 are titles.
Txt { property real pt: 12; font.pixelSize: Math.round(pt * Theme.size / 11.25) }
