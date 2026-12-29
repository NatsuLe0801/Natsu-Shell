// Bar.qml — layout bar: Workspaces bên trái, Clock giữa, Power cuối bên phải (ROADMAP 1.5 + P4 kéo sớm).
// Margin trái/phải theo waybar (marginX); căn giữa dọc do surface PanelWindow lo.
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

    Power {
        anchors {
            right: parent.right
            verticalCenter: parent.verticalCenter
            rightMargin: Theme.marginX
        }
        screen: root.screen
    }
}