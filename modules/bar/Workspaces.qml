// Workspaces pill — 5 ô tròn số 1-5 (thay style pacman cũ).
// Ô active: nền lime (màu clock) + chữ tối; active/hover giãn ngang thành bầu dục dẹt; ô thường: tròn trong suốt, chữ fg.
// Click ô N: Hyprland.dispatch("workspace N") — workspace chưa có thì Hyprland tự tạo.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs
import qs.modules.common

Pill {
    id: pill

    // Screen object của màn hình mà bar này đứng (truyền từ shell.qml delegate)
    property var screen: null

    readonly property int circle: 20        // đường kính ô tròn (geometry riêng của module)
    readonly property int circleActive: 26  // ô active giãn ngang thành hình bầu dục dẹt

    Row {
        spacing: Theme.spacingPill

        Repeater {
            model: 5

            delegate: Rectangle {
                id: cell
                // active hoặc hover đều giãn ngang thành bầu dục dẹt
                width: (cell.active || ma.containsMouse) ? pill.circleActive : pill.circle
                height: pill.circle
                radius: height / 2   // luôn bo hết chiều cao -> tròn khi 20x20, stadium khi giãn ngang
                // active = nền lime (màu clock); hover ô thường = gray
                color: cell.active ? Theme.lime : (ma.containsMouse ? Theme.gray : "transparent")
                Behavior on color { PropertyAnimation { duration: Theme.durMicro } }

                readonly property int num: index + 1
                // Active theo monitor của chính screen này (monitor.activeWorkspace),
                // không theo focus toàn cục — bar màn nào hiện workspace active màn đó
                readonly property var mon: pill.screen !== null ? Hyprland.monitorFor(pill.screen) : null
                readonly property bool active:
                    cell.mon !== null
                    && cell.mon.activeWorkspace !== null
                    && String(cell.mon.activeWorkspace.name) === String(num)

                Text {
                    anchors.centerIn: parent
                    text: cell.num
                    color: cell.active ? Theme.bg : Theme.fg   // chữ tối trên nền lime: tương phản ~10:1
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontBarSize
                    font.bold: true
                }

                // ô active giãn ngang nhẹ thành hình bầu dục, curve springPop của Theme
                Behavior on width {
                    PropertyAnimation {
                        duration: Theme.durSurface
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: [0.55, -0.68, 0.48, 1.682]
                    }
                }

                MouseArea {
                    id: ma
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    // Hyprland 0.57: dispatch qua socket là Lua -> phải gọi dispatcher object
                    onClicked: Hyprland.dispatch('hl.dsp.focus({ workspace = "' + cell.num + '" })')
                }
            }
        }
    }
}