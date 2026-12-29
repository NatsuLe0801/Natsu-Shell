// Power button — đầu cuối bên phải bar (ROADMAP Phase 4, kéo lên sớm theo yêu cầu user 2026-12-30).
// CHỈ có symbol, không nền (yêu cầu user); accent purple #D2A6FF.
// Menu style: hàng nút icon-only (không nhãn) nằm ngay trái symbol, mở thì trượt
// từ phải sang trái (offsetScale 1->0, cùng trick rightMargin/opacity session Wrapper).
// Glyph MDI nằm ở Plane 15 (U+F0000-U+FFFFF, > 0xFFFF) -> String.fromCharCode TRUNCATE
// xuống 1 code unit (0xf0425 thành 0x425 = chữ Cyrillic Х trông như X!). Phải ghép surrogate pair.
// Action: shutdown/reboot qua loginctl (polkit đã verify cho phép, session active);
//         logout qua Hyprland dispatch Lua hl.dsp.exit() (cú pháp cũ đã chết ở 0.57).
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs

Item {
    id: root

    property var screen: null
    property bool menuOpen: false

    // 1 = đóng (trượt ra ngoài mép phải), 0 = mở (về vị trí restsát trái symbol)
    property real offsetScale: 1

    onMenuOpenChanged: offsetScale = menuOpen ? 0 : 1

    readonly property int gap: 6
    readonly property int btnSz: Theme.pillH

    implicitWidth: icon.width + 8
    implicitHeight: Theme.pillH

    // UTF-16 surrogate pair cho codepoint > 0xFFFF (fromCharCode truncate mất phần cao)
    function pua(cp) {
        const v = cp - 0x10000
        return String.fromCharCode(0xD800 + (v >> 10), 0xDC00 + (v & 0x3FF))
    }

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

    // ---- hàng nút icon-only: restsát bên trái symbol, tràn ra ngoài bounds (Item không clip) ----
    Row {
        id: menuRow
        spacing: 4
        // mở: mép phải chạm mép trái symbol; đóng: trượt sang phải đủ xa để ra ngoài mép màn
        x: (icon.x - root.gap - menuRow.width)
            + ((root.width + 8) - (icon.x - root.gap - menuRow.width)) * root.offsetScale
        opacity: 1 - root.offsetScale
        visible: root.offsetScale < 1

        Repeater {
            model: [
                { glyph: 0xf0343, color: Theme.fg,    cmd: "logout" },
                { glyph: 0xf0709, color: Theme.amber, cmd: "reboot" },
                { glyph: 0xf0425, color: Theme.red,   cmd: "poweroff" }
            ]

            delegate: Rectangle {
                // không khai required modelData: theo convention repo (xem Launcher.qml)
                width: root.btnSz
                height: root.btnSz
                radius: Theme.radiusItem
                color: btnMa.containsMouse ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(1, 1, 1, 0.06)
                Behavior on color { PropertyAnimation { duration: Theme.durMicro } }

                Text {
                    anchors.centerIn: parent
                    text: root.pua(modelData.glyph)
                    color: modelData.color
                    font.family: Theme.fontFamily
                    font.pixelSize: 16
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

    Text {
        id: icon
        x: root.width - width - 4
        anchors.verticalCenter: parent.verticalCenter
        text: root.pua(0xf0425)   // nf-md-power
        color: iconMa.containsMouse ? Qt.lighter(Theme.purple, 1.3) : Theme.purple
        font.family: Theme.fontFamily
        font.pixelSize: 16
        font.bold: true
        Behavior on color { PropertyAnimation { duration: Theme.durMicro } }
    }

    MouseArea {
        id: iconMa
        x: icon.x - 4
        y: 0
        width: icon.width + 8
        height: parent.height
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.menuOpen = !root.menuOpen
    }
}