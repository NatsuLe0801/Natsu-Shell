pragma ComponentBehavior: Bound
// Pill workspaces: 5 ô tròn 1-5, active giãn ngang thành oval.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs
import qs.modules.common

Pill {
    id: pill

    property var screen: null

    readonly property int circle: 20
    readonly property int circleActive: 26

    Row {
        spacing: Theme.spacingPill

        Repeater {
            model: 5

            delegate: Rectangle {
                id: cell
                required property int index

                width: (cell.active || ma.containsMouse) ? pill.circleActive : pill.circle
                height: pill.circle
                radius: height / 2
                color: cell.active ? Theme.lime : (ma.containsMouse ? Theme.gray : "transparent")
                Behavior on color { PropertyAnimation { duration: Theme.durMicro } }

                readonly property int num: index + 1
                // Active theo monitor riêng của bar này, không theo focus toàn cục
                readonly property var mon: pill.screen !== null ? Hyprland.monitorFor(pill.screen) : null
                readonly property bool active:
                    cell.mon !== null
                    && cell.mon.activeWorkspace !== null
                    && String(cell.mon.activeWorkspace.name) === String(num)

                Text {
                    anchors.centerIn: parent
                    text: cell.num
                    color: cell.active ? Theme.bg : Theme.fg
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontBarSize
                    font.bold: true
                }

                Behavior on width {
                    PropertyAnimation {
                        duration: Theme.durSurface
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theme.springPop
                    }
                }

                MouseArea {
                    id: ma
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    // Hyprland 0.57: dispatch là Lua -> gọi dispatcher object
                    onClicked: Hyprland.dispatch('hl.dsp.focus({ workspace = "' + cell.num + '" })')
                }
            }
        }
    }
}