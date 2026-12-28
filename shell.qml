// Natsu Shell — entry point duy nhất.
// Một PanelWindow trong suốt mỗi màn hình; widget được host trực tiếp ở đây.
//@ pragma UseQApplication
import QtQuick
import Quickshell
import qs
import qs.modules.bar

ShellRoot {
    Variants {
        model: Quickshell.screens

        delegate: PanelWindow {
            // quickshell 0.3.x: delegate phải tự khai báo property này
            property var modelData
            screen: modelData
            anchors {
                top: true
                left: true
                right: true
            }
            implicitHeight: 36
            exclusiveZone: implicitHeight
            exclusionMode: ExclusionMode.Auto
            color: "transparent"

            // Tạm host clock giữa màn hình; Bar.qml đầy đủ sẽ ở bước sau
            Clock {
                anchors.centerIn: parent
            }

            Workspaces {
                anchors {
                    left: parent.left
                    verticalCenter: parent.verticalCenter
                    leftMargin: Theme.marginX
                }
                screenName: modelData.name
            }
        }
    }
}