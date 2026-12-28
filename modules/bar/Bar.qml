// Bar.qml — layout bar: Workspaces bên trái, Clock giữa (ROADMAP 1.5).
// Margin trái theo waybar (marginX); căn giữa dọc do surface PanelWindow lo.
// Module sau (Mpris/Tray/...) sẽ thêm vào hàng trái theo thứ tự waybar.
import QtQuick
import qs

Item {
    id: root

    property var screen: null

    Workspaces {
        anchors {
            left: parent.left
            verticalCenter: parent.verticalCenter
            leftMargin: Theme.marginX
        }
        screen: root.screen
    }

    Clock {
        anchors.centerIn: parent
    }
}