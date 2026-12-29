pragma ComponentBehavior: Bound
// Power button + drawer menu: đăng xuất / khởi động lại / tắt nguồn.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs

Item {
    id: root

    property var screen: null
    property bool menuOpen: false
    // 1 = đóng (panel ngoài mép phải), 0 = mở (rest sát mép)
    property real offsetScale: 1

    onMenuOpenChanged: offsetScale = menuOpen ? 0 : 1

    readonly property color accent: Theme.purple
    readonly property int btnSz: Math.round((screen?.height ?? 1080) * 0.0625)
    readonly property int btnIconSz: Math.round(btnSz * 0.45)
    readonly property int btnRadius: Math.round(btnSz * 0.25)
    readonly property int menuSpacing: Math.round(btnSz * 0.16)
    readonly property int panelPad: Math.round(btnSz * 0.28)
    readonly property int panelRadius: Math.round(btnSz * 0.31)
    readonly property int iconPad: 4
    readonly property real restAlpha: 0.09
    readonly property real hoverAlpha: 0.15

    implicitWidth: icon.width + iconPad * 2
    implicitHeight: Theme.pillH

    // codepoint > 0xFFFF: fromCharCode truncate mất phần cao -> ghép surrogate pair
    function pua(cp) {
        const v = cp - 0x10000
        return String.fromCharCode(0xD800 + (v >> 10), 0xDC00 + (v & 0x3FF))
    }

    // Hyprland 0.57: logout qua hl.dsp.exit() (cú pháp cũ đã chết)
    function runAction(cmd) {
        root.menuOpen = false
        if (cmd === "logout") {
            Hyprland.dispatch("hl.dsp.exit()")
        } else {
            Quickshell.execDetached(["loginctl", cmd])
        }
    }

    Behavior on offsetScale {
        PropertyAnimation { duration: Theme.durStandard; easing.type: Easing.OutCubic }
    }

    Text {
        id: icon
        x: root.width - width - root.iconPad
        anchors.verticalCenter: parent.verticalCenter
        text: root.pua(0xf0425)   // nf-md-power
        color: iconMa.containsMouse ? Qt.lighter(root.accent, 1.3) : root.accent
        font.family: Theme.fontFamily
        font.pixelSize: 16
        font.bold: true
        Behavior on color { PropertyAnimation { duration: Theme.durMicro } }
    }

    MouseArea {
        id: iconMa
        x: icon.x - root.iconPad
        y: 0
        width: icon.width + root.iconPad * 2
        height: parent.height
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.menuOpen = !root.menuOpen
    }

    // drawer: surface riêng full-screen, panel restsát mép phải, giữa chiều dọc
    PanelWindow {
        screen: root.screen
        visible: root.offsetScale < 1
        anchors { top: true; left: true; right: true; bottom: true }
        exclusiveZone: 0
        exclusionMode: ExclusionMode.Ignore
        aboveWindows: true
        focusable: true
        color: "transparent"
        WlrLayershell.namespace: "natsu-power-menu"

        // click ra ngoài panel -> đóng
        MouseArea {
            anchors.fill: parent
            onClicked: root.menuOpen = false
        }

        Rectangle {
            id: menuPanel
            // mở: restsát mép phải; đóng: trượt ra ngoài mép màn
            x: (parent.width - width) + width * root.offsetScale
            anchors.verticalCenter: parent.verticalCenter
            opacity: 1 - root.offsetScale
            width: root.btnSz + root.panelPad * 2
            height: menuCol.height + root.panelPad * 2
            // chỉ bo hai góc trái; góc phải vuông dính mép màn
            topLeftRadius: root.panelRadius
            bottomLeftRadius: root.panelRadius
            color: Qt.rgba(Theme.bg.r, Theme.bg.g, Theme.bg.b, Theme.surfaceAlpha)

            Column {
                id: menuCol
                spacing: root.menuSpacing
                anchors.centerIn: parent

                Repeater {
                    model: [
                        { glyph: 0xf0343, color: Theme.fg,    cmd: "logout" },
                        { glyph: 0xf0709, color: Theme.amber, cmd: "reboot" },
                        { glyph: 0xf0425, color: Theme.red,   cmd: "poweroff" }
                    ]

                    delegate: Rectangle {
                        id: btn
                        required property var modelData

                        width: root.btnSz
                        height: root.btnSz
                        radius: root.btnRadius
                        color: btnMa.containsMouse ? Qt.rgba(1, 1, 1, root.hoverAlpha) : Qt.rgba(1, 1, 1, root.restAlpha)
                        Behavior on color { PropertyAnimation { duration: Theme.durMicro } }

                        Text {
                            anchors.centerIn: parent
                            text: root.pua(modelData.glyph)
                            color: modelData.color
                            font.family: Theme.fontFamily
                            font.pixelSize: root.btnIconSz
                            font.bold: true
                        }

                        MouseArea {
                            id: btnMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.runAction(modelData.cmd)
                        }
                    }
                }
            }
        }
    }
}