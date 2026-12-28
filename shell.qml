// Natsu Shell — entry point duy nhất.
// Phase 0: khung bar trong suốt, chưa có widget (widget thêm từ Phase 1).
//@ pragma UseQApplication
import QtQuick
import Quickshell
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
        }
    }
}