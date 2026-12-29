pragma ComponentBehavior: Bound
// Clock pill — HH:mm:ss, accent lime.
// Item wrapper vì SystemClock không phải QQuickItem.
import QtQuick
import Quickshell
import qs
import qs.modules.common

Item {
    id: root
    implicitWidth: pill.width
    implicitHeight: pill.height

    SystemClock {
        id: clock
    }

    Pill {
        id: pill

        Text {
            text: Qt.formatTime(clock.date, "HH:mm:ss")
            color: Theme.lime
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontBarSize
            font.bold: true
        }
    }
}