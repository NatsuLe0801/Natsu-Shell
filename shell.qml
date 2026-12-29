// Natsu Shell — entry point duy nhất.
// Một PanelWindow trong suốt mỗi màn hình; widget được host trực tiếp ở đây.
//@ pragma UseQApplication
import QtQuick
import Quickshell
import qs.modules.bar
import qs.modules.launcher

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
            implicitHeight: Theme.barSurfaceH
            exclusiveZone: Theme.barZoneH   // chỉ reserved 36px; phần còn lại là surface trong suốt để pill căn giữa khoảng trống
            exclusionMode: ExclusionMode.Auto
            color: "transparent"

            Bar {
                anchors.fill: parent
                screen: modelData
            }
        }
    }

    // Launcher overlay (Super+Space) — một instance, tự chọn màn theo focus
    Launcher {}
}