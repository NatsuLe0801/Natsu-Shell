pragma ComponentBehavior: Bound
// Launcher overlay (Super+Space): thanh tìm kiếm app, glass blur sau box.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs

PanelWindow {
    id: root

    property bool open: false
    property string query: ""
    property int selected: 0
    property var apps: []       // {name, generic, icon, exec, key}
    property var results: []
    property var targetScreen: null
    property var usage: ({})    // usage[key] = {count, last(epoch)}
    readonly property string usagePath: Quickshell.env("HOME") + "/.local/share/natsu-shell/launcher-usage.tsv"

    // geometry/style (macOS Spotlight)
    readonly property string uiFont: "Adwaita Sans"
    readonly property int boxW: 700
    readonly property int rowH: 48
    readonly property int rowGap: 2
    readonly property int searchH: 64
    readonly property int maxRows: 8
    readonly property color glass: Qt.rgba(Theme.bg.r, Theme.bg.g, Theme.bg.b, Theme.glassAlpha)
    readonly property int iconSz: 32
    readonly property real borderAlpha: 0.10

    Component.onCompleted: {
        if (Quickshell.screens.length > 0) targetScreen = Quickshell.screens[0]
    }

    IpcHandler {
        target: "launcher"
        function toggle() { root.open ? root.closeIt() : root.openIt() }
        function open() { root.openIt() }
        function close() { root.closeIt() }
    }

    function pickScreen() {
        for (const s of Quickshell.screens) {
            const m = Hyprland.monitorFor(s)
            if (m !== null && m.focused === true) return s
        }
        return Quickshell.screens.length > 0 ? Quickshell.screens[0] : null
    }

    function openIt() {
        const scr = pickScreen()
        if (scr === null) return
        targetScreen = scr
        query = ""
        input.text = ""
        refresh()
        rescan()
        open = true
        // fade-in tại vị trí cuối; không slide vì Behavior on y anim cả bước đặt vị trí đầu
        box.opacity = 0
        openTimer.start()
    }
    // .desktop cài sau lúc khởi động shell phải được thấy: quét lại mỗi lần mở
    function rescan() {
        if (appProc.running) return
        appProc.running = true
    }
    function closeIt() { open = false }
    function baseY() { return Math.round((root.height - box.height) / 2) }
    function resultsH() {
        if (root.results.length > 0) return root.results.length * (root.rowH + root.rowGap) - root.rowGap
        return root.query.length > 0 ? root.rowH : 0
    }

    Timer {
        id: openTimer
        interval: 16
        onTriggered: { box.opacity = 1; input.forceActiveFocus() }
    }

    function refresh() {
        const q = query.trim().toLowerCase()
        let list = apps
        if (q.length > 0) {
            list = apps.filter(a =>
                a.name.toLowerCase().includes(q) || a.generic.toLowerCase().includes(q))
        }
        list = list.slice().sort((a, b) => {
            // empty-query: app đã mở nổi đầu theo thời gian gần nhất (count phụ khi trùng)
            if (q.length === 0) {
                const ua = usage[a.key]
                const ub = usage[b.key]
                if (ua && ub) return ub.last !== ua.last ? ub.last - ua.last : ub.count - ua.count
                if (ua) return -1
                if (ub) return 1
            }
            // khớp đầu tên đứng trước, còn lại theo bảng chữ cái
            const as = q.length > 0 && a.name.toLowerCase().startsWith(q) ? 0 : 1
            const bs = q.length > 0 && b.name.toLowerCase().startsWith(q) ? 0 : 1
            return as !== bs ? as - bs : a.name.localeCompare(b.name)
        })
        results = list.slice(0, maxRows)
        selected = 0
    }

    function parseApps(text) {
        const list = []
        for (const line of text.split("\n")) {
            if (!line) continue
            const parts = line.split("\t")
            if (parts.length < 5 || !parts[0] || !parts[3]) continue
            list.push({ name: parts[0], generic: parts[1], icon: parts[2], exec: parts[3], key: parts[4] })
        }
        apps = list.sort((a, b) => a.name.localeCompare(b.name))
        refresh()
    }

    function launch(app) {
        const now = Math.floor(Date.now() / 1000)
        const u = usage[app.key]
        usage[app.key] = { count: u ? u.count + 1 : 1, last: now }
        appendUsage(app.key, now)
        Quickshell.execDetached(["sh", "-c", app.exec])
        closeIt()
    }
    function launchSelected() {
        if (selected >= 0 && selected < results.length) launch(results[selected])
    }

    Process {
        id: appProc
        command: ["sh", "-c", `
for d in /usr/share/applications /usr/local/share/applications "$HOME/.local/share/applications" \
         /var/lib/flatpak/exports/share/applications "$HOME/.local/share/flatpak/exports/share/applications"; do
  [ -d "$d" ] || continue
  for f in "$d"/*.desktop; do
    [ -f "$f" ] || continue
    grep -qE '^(NoDisplay|Hidden)=true' "$f" && continue
    name=$(grep -m1 '^Name=' "$f" | cut -d= -f2-)
    gen=$(grep -m1 '^GenericName=' "$f" | cut -d= -f2-)
    icon=$(grep -m1 '^Icon=' "$f" | cut -d= -f2-)
    exe=$(grep -m1 '^Exec=' "$f" | cut -d= -f2- | sed 's/ *%[a-zA-Z]//g')
    [ -n "$name" ] && [ -n "$exe" ] && printf '%s\t%s\t%s\t%s\t%s\n' "$name" "$gen" "$icon" "$exe" "$f"
  done
done`]
        running: true
        stdout: StdioCollector {
            onStreamFinished: root.parseApps(text)
        }
    }

    Process {
        id: usageRead
        command: ["cat", root.usagePath]
        running: true
        stdout: StdioCollector {
            onStreamFinished: root.parseUsage(text)
        }
    }
    Process {
        id: usageAppend
    }

    function parseUsage(text) {
        const map = ({})
        for (const line of text.split("\n")) {
            if (!line) continue
            const parts = line.split("\t")
            if (parts.length < 2 || !parts[1]) continue
            const e = parseInt(parts[0], 10)
            if (isNaN(e)) continue
            const cur = map[parts[1]]
            map[parts[1]] = { count: cur ? cur.count + 1 : 1, last: cur ? Math.max(cur.last, e) : e }
        }
        usage = map
        refresh()
    }

    function appendUsage(key, epoch) {
        // argv thuần (không nội suy key vào shell) — key chứa space/quote vẫn an toàn
        usageAppend.command = [
            "sh", "-c",
            "mkdir -p \"$(dirname \"$3\")\" && printf '%s\\t%s\\n' \"$1\" \"$2\" >> \"$3\"",
            "launcher-usage", String(epoch), key, root.usagePath,
        ]
        usageAppend.running = true
    }

    screen: targetScreen
    visible: open
    anchors { top: true; left: true; right: true; bottom: true }
    exclusiveZone: 0
    exclusionMode: ExclusionMode.Ignore
    aboveWindows: true
    focusable: true
    color: "transparent"
    WlrLayershell.namespace: "natsu-launcher"
    // blur per-pixel CHỈ sau box: region theo item box, tự cập nhật khi box slide/đổi cỡ
    BackgroundEffect.blurRegion: Region { item: box; radius: 20 }

    MouseArea {
        anchors.fill: parent
        onClicked: root.closeIt()
    }

    Rectangle {
        id: box
        width: Math.min(root.boxW, root.width - 200)
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.baseY()
        height: root.searchH + root.resultsH() + 10
        radius: 20
        color: root.glass
        opacity: 1
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, root.borderAlpha)
        Behavior on opacity { PropertyAnimation { duration: Theme.durStandard; easing.type: Easing.OutCubic } }

        // nuốt click trong box, không cho đóng khi click vùng padding
        MouseArea { anchors.fill: parent; onClicked: {} }

        Row {
            id: searchRow
            width: parent.width - 40
            anchors { top: parent.top; topMargin: 20; horizontalCenter: parent.horizontalCenter }
            spacing: 14

            Text {
                // nf-fa-search; fromCharCode tránh ký tự PUA trong file
                text: String.fromCharCode(0xf002)
                color: Theme.gray
                font.family: Theme.fontFamily
                font.pixelSize: 22
                anchors.verticalCenter: parent.verticalCenter
            }
            TextInput {
                id: input
                width: parent.width - 34
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.fg
                selectionColor: Theme.gray
                font.family: root.uiFont
                font.pixelSize: 22
                clip: true
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: !input.text && !input.activeFocus
                    text: "Tìm kiếm…"
                    color: Theme.gray
                    font: input.font
                }
                onTextChanged: { root.query = text; root.refresh() }
                Keys.onUpPressed: root.selected = Math.max(0, root.selected - 1)
                Keys.onDownPressed: root.selected = Math.min(root.results.length - 1, root.selected + 1)
                Keys.onReturnPressed: root.launchSelected()
                Keys.onEnterPressed: root.launchSelected()
                Keys.onEscapePressed: root.closeIt()
            }
        }

        Column {
            id: resultList
            width: parent.width - 24
            anchors { top: parent.top; topMargin: root.searchH + 4; horizontalCenter: parent.horizontalCenter }
            spacing: root.rowGap

            Repeater {
                model: root.results

                delegate: Rectangle {
                    required property var modelData
                    required property int index

                    width: resultList.width
                    height: root.rowH
                    radius: 12
                    // dòng selected = chip glass (trắng trong mờ + viền sáng) trên nền đã blur của box
                    color: index === root.selected ? Qt.rgba(1, 1, 1, 0.12) : "transparent"
                    border.width: 1
                    border.color: index === root.selected ? Qt.rgba(1, 1, 1, 0.16) : "transparent"
                    Behavior on color { PropertyAnimation { duration: Theme.durMicro } }

                    RowLayout {
                        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 12; rightMargin: 12 }
                        spacing: 12

                        // icon bo tròn kiểu squircle macOS
                        Rectangle {
                            Layout.preferredWidth: root.iconSz; Layout.preferredHeight: root.iconSz
                            radius: 8
                            clip: true
                            color: "transparent"
                            Image {
                                anchors.fill: parent
                                source: modelData.icon !== "" && Quickshell.hasThemeIcon(modelData.icon)
                                        ? Quickshell.iconPath(modelData.icon) : ""
                                sourceSize.width: root.iconSz; sourceSize.height: root.iconSz
                                visible: status === Image.Ready
                            }
                        }
                        Text {
                            Layout.fillWidth: true
                            text: modelData.name
                            color: Theme.fg
                            font.family: root.uiFont
                            font.pixelSize: 15
                            elide: Text.ElideRight
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: root.selected = index
                        onClicked: root.launch(modelData)
                    }
                }
            }

            Text {
                visible: root.query.length > 0 && root.results.length === 0
                width: parent.width
                height: root.rowH
                text: "Không có kết quả"
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                color: Theme.gray
                font.family: root.uiFont
                font.pixelSize: 14
            }
        }
    }
}