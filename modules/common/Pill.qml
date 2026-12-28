// Viên pill Half-Moon: nền bg, bo đầy đủ, padding ngang padX. Linh kiện của mọi module bar.
import QtQuick
import Quickshell
import qs
import qs.modules.common

Rectangle {
    id: pill
    height: Theme.pillH
    width: row.width + Theme.padX * 2
    radius: Theme.radiusPill
    color: Theme.bg

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 6
    }

    default property alias content: row.children
}