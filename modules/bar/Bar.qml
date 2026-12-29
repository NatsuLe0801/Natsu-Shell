pragma ComponentBehavior: Bound
// Layout bar: Workspaces trái, Clock giữa, Power phải.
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