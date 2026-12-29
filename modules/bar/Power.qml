// Power button — đầu cuối bên phải bar (ROADMAP Phase 4, kéo lên sớm theo yêu cầu user 2026-12-30).
// Bar chỉ có symbol (không nền), accent purple #D2A6FF.
// Menu = panel kiểu Caelestia (đọc source caelestia-dots/shell 2026-12-30): silhouette tĩnh là
// rounded-rect bo góc (rounding.extraLarge = 28px ở cỡ nút mặc định của họ); nền glass SÁT mép
// màn bên phải, cột nút icon-only fits-content; mở thì trượt từ ngoài mép phải vào
// (offsetScale 1->0 + x/opacity, trick rightMargin của caelestia session Wrapper).
// Cái "sừng" trong video reference là deform của blob SDF shader (drawers/PanelBlobs.qml) lúc mở —
// KHÔNG phải hình tĩnh; đã bỏ theo user chốt.
// Glyph MDI nằm ở Plane 15 (U+F0000-U+FFFFF, > 0xFFFF) -> String.fromCharCode TRUNCATE
// xuống 1 code unit (0xf0425 thành 0x425 = chữ Cyrillic Х trông như X!). Phải ghép surrogate pair.
// Action: shutdown/reboot qua loginctl (polkit đã verify cho phép, session active);
//         logout qua Hyprland dispatch Lua hl.dsp.exit() (cú pháp cũ đã chết ở 0.57).
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs

Item {
    id: root

    property var screen: null
    property bool menuOpen: false

    // 1 = đóng (panel nằm ngoài mép phải), 0 = mở (rest sát mép phải)
    property real offsetScale: 1

    onMenuOpenChanged: offsetScale = menuOpen ? 0 : 1

    readonly property int btnSz: Math.round((screen?.height ?? 1080) * 0.0625)   // ~90px @1440p
    readonly property int btnIconSz: Math.round(btnSz * 0.45)
    readonly property int btnRadius: Math.round(btnSz * 0.25)
    readonly property int menuSpacing: Math.round(btnSz * 0.16)
    readonly property int panelPad: Math.round(btnSz * 0.28)
    readonly property int panelRadius: Math.round(btnSz * 0.31)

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

    // ---- drawer: surface riêng full-screen, panel restsát mép phải, giữa chiều dọc ----
    PanelWindow {
        screen: root.screen
        visible: root.offsetScale < 1
        anchors { top: true; left: true; right: true; bottom: true }
        exclusiveZone: 0
        exclusionMode: ExclusionMode.Ignore
        aboveWindows: true
        focusable: true   // giống Launcher: surface nhận input, click ra ngoài đóng được
        color: "transparent"
        WlrLayershell.namespace: "natsu-power-menu"

        // click ra ngoài panel -> đóng (drawer mode)
        MouseArea {
            anchors.fill: parent
            onClicked: root.menuOpen = false
        }

        // Panel: rounded-rect silhouette tĩnh theo repo Caelestia (bo góc = token extraLarge)
        Rectangle {
            id: menuPanel
            // mở: restsát mép phải; đóng: trượt ra ngoài mép màn
            x: (parent.width - width) + width * root.offsetScale
            anchors.verticalCenter: parent.verticalCenter
            opacity: 1 - root.offsetScale
            width: root.btnSz + root.panelPad * 2
            height: menuCol.height + root.panelPad * 2
            // chỉ bo hai góc trái; góc phải vuông dính mép màn (reference Caelestia: mép phải
            // sát màn nên không lộ bo góc phải)
            topLeftRadius: root.panelRadius
            bottomLeftRadius: root.panelRadius
            color: Qt.rgba(Theme.bg.r, Theme.bg.g, Theme.bg.b, 0.88)   // ROADMAP 2.3 popup surface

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
                        // không khai required modelData: theo convention repo (xem Launcher.qml)
                        width: root.btnSz
                        height: root.btnSz
                        radius: root.btnRadius
                        color: btnMa.containsMouse ? Qt.rgba(1, 1, 1, 0.15) : Qt.rgba(1, 1, 1, 0.09)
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