// Clock pill — HH:mm:ss 24h (giống format waybar cũ), accent lime.
// Nguồn giờ: SystemClock type của quickshell (C++, event-driven) — không QML Timer.
// Defaults đã là enabled=true, precision=Seconds nên chỉ cần instantiate.
// Wrapper Item vì SystemClock không phải QQuickItem -> không vào được content của Pill.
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