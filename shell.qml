//@ pragma UseQApplication
pragma ComponentBehavior: Bound
// Entry point: PanelWindow bar trong suốt mỗi màn hình + Launcher overlay.
import QtQuick
import Quickshell
import qs.modules.bar
import qs.modules.launcher

ShellRoot {
    Variants {
        model: Quickshell.screens

        delegate: PanelWindow {
            // quickshell 0.3.x: delegate phải tự khai báo property này
            required property var modelData
            screen: modelData
            anchors {
                top: true
                left: true
                right: true
            }
            implicitHeight: Theme.barSurfaceH
            exclusiveZone: Theme.barZoneH   // reserved 36px; phần còn lại trong suốt để pill căn giữa
            exclusionMode: ExclusionMode.Auto
            color: "transparent"

            Bar {
                anchors.fill: parent
                screen: modelData
            }
        }
    }

    Launcher {}
}