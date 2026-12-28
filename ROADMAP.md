# Lộ trình thiết kế Natsu-Shell — Quickshell Shell "Half Moon" (v2, đã vá theo review)

> Mục tiêu: một shell Quickshell **nhanh** (0% CPU khi idle, 60fps khi animate) và **đẹp** (giữ nguyên tinh thần giao diện waybar "Half Moon" user đang ưng), viết cho Quickshell 0.3.2 + Hyprland 0.57.2, làm bởi 1 người.
>
> Nguyên tắc nền (theo CLAUDE.md): đơn giản tối đa, không speculative, mỗi dòng code truy được về yêu cầu. Học end4pc ở **hành vi và kiến trúc data/UI**, KHÔNG copy độ phức tạp (1000+ file, Material 3 tokens, panel family, 100 widget) — đó là rice cá nhân hóa của tác giả, không phải chuẩn cần bắt chước.

**Mọi số liệu máy thật dưới đây đã verify trên máy của bạn ngày 2026-12-28**, không suy đoán: layout waybar (`config.jsonc`), nhóm module (`ModulesGroups`), daemon thông báo (`dunst` PID 1461, dbus-activated; **swaync KHÔNG cài**), thiết bị sáng (`/sys/class/backlight` **rỗng**, `brightnessctl` **không cài**), nguồn nhiệt (`hwmon1 = nvme`, `hwmon5 = coretemp`), module Quickshell có trong `/usr/lib/qt6/qml/Quickshell/` (có `Networking`, KHÔNG có Wallpapers), công cụ đo (`pidstat` không có → sysstat chưa cài).

---

## 1. Kiến trúc source

### 1.1. Cây thư mục (mức khởi đầu — mở rộng khi thật sự cần)

Mỗi file ghi rõ phase nào nhận nó, để không hiểu sai phạm vi từng phase:

```
Natsu-Shell/
├── shell.qml                 # [P0] Entry point duy nhất: ShellRoot + Variants(screens) → PanelWindow bar
├── qmldir                    # [P0] khai báo module root `qs`
├── Theme.qml                 # [P0] pragma Singleton — TOÀN BỘ design token (màu, font, radius, spacing, motion)
├── services/
│   ├── qmldir
│   ├── Audio.qml             # [P2] Singleton mỏng bọc Pipewire.defaultSink + defaultSource (mic)
│   ├── Battery.qml           # [P2] Singleton bọc UPower.displayDevice
│   └── Clock.qml             # [P1] Singleton Time + Timer tính đến phút kế tiếp
└── modules/
    ├── qmldir
    ├── common/
    │   ├── qmldir
    │   └── Pill.qml          # [P0] viên nang nền — linh kiện của mọi module
    └── bar/
        ├── qmldir
        ├── Bar.qml           # [P1] RowLayout theo đúng thứ tự phía waybar (xem 1.5)
        ├── Workspaces.qml    # [P1] Repeater + Hyprland.workspaces (đọc thẳng, không cần service)
        ├── Clock.qml         # [P1]
        ├── Volume.qml        # [P2] sink
        ├── Mic.qml           # [P2] source — pill mute micro (có thật ở waybar: pulseaudio#microphone)
        ├── DotUpdate.qml     # [P3] pill tĩnh, on-click gọi DotsUpdate.sh (không data source)
        ├── Mpris.qml         # [P3]
        ├── Tray.qml          # [P3]
        └── Power.qml         # [P4] pill + popup — KHÔNG xuất hiện trước P4
```

**Phase 1-2 chỉ chạm ~11 file** (không gồm Tray/Power/MPRIS). Không dựng 20 thư mục cho 5 file. Mỗi phase mới được phép thêm thư mục nếu deliverable của nó đòi hỏi (xem Section 4).

> **Power pill KHÔNG phải "nút chết" ở phase nào cả.** Bản v1 để Power.qml trong cây Phase 1-2 trong khi popup của nó chỉ có ở Phase 4 — vừa thừa phạm vi, vừa tạo ra một nút bấm không làm gì. Quyết định: **Power pill xuất hiện từ Phase 4, cùng lúc với popup của nó.** Đầu bên phải bar trong Phase 1-3 là pill Mic/Volume; rule bo góc "pill cuối bên phải = 15/0/0/50" áp cho pill cuối đang có, không hardcode vào Power.

### 1.2. Vai trò từng tầng

| Tầng | Quy tắc | Học từ đâu |
|---|---|---|
| `shell.qml` | Chỉ đăng ký panel, không chứa layout. ShellRoot gần như rỗng. | end4 (`shell.qml`) |
| `Theme.qml` | Single source of truth duy nhất cho màu/size/motion. Đổi theme sau này = sửa 1 file. | end4 (`Appearance.qml`) nhưng thu nhỏ còn ~25 dòng token, KHÔNG phải Material 3 |
| `services/` | Data thuần, singleton, không biết gì về UI. UI chỉ đọc property. Tối đa 3 service (Audio/Battery/Clock). Workspaces KHÔNG cần service — đọc thẳng `Hyprland.workspaces`. | end4 (`services/` 62 file → ta chỉ cần 3) |
| `modules/common/` | Widget dùng chung. Bắt đầu CHỈ với Pill. Thêm widget khi widget thứ 2 cần nó (rule of two). | end4 (`widgets/Pill.qml`) + bản Pill.qml cũ của user |
| `modules/bar/` | Mỗi module waybar = 1 file QML. | end4 (`modules/ii/bar/`) + cấu trúc Modules/ của dotfiles |

### 1.3. Convention bắt buộc (Quickshell 0.3.2)

- **Import absolute**: `import qs.services`, `import qs.modules.bar` — TUYỆT ĐỐI không dùng `../common` (bản cũ dotfiles lẫn lộn cả 2 style, đây là lỗi phải bỏ).
- **Variants delegate phải tự khai báo `property var modelData`** — từ 0.3.x delegate không còn tự inject. Đây là bẫy hay gặp nhất khi port code 0.2.
- **Enum, không string**: `WlrLayershell.layer: WlrLayer.Background` (không phải `"background"` như guide 0.2 trên mạng).
- **Config path không canonicalize từ 0.3.0**: symlink đúng 1 cấp `~/.config/quickshell/natsu-shell -> ~/Natsu-Shell`. Đổi tên symlink = mất state/cache cũ.
- **Guard null**: chạy ngoài Hyprland hoặc khi monitor rút ra, `Hyprland.activeToplevel`/`workspaces` có thể null/rỗng. Mọi binding phải re-evaluate được, không cache object screen vào singleton.
- **Không có module Wallpapers** trong 0.3.2 (đã kiểm: `/usr/lib/qt6/qml/Quickshell/` chỉ có Bluetooth, DBusMenu, Hyprland, I3, Io, Networking, Services, Wayland, Widgets, WindowManager, X11). Wallpaper xử lý bằng script riêng (như waybar #custom-cycle_wall), không nằm trong shell.
- **IPC CLI**: `quickshell msg` đã **deprecated** — dùng `quickshell ipc call` (đã kiểm trong `quickshell --help`). Xem Phase 5.

### 1.4. Shell skeleton tham chiếu (đã kiểm chứng pattern chạy được với bản cũ của user)

```qml
// shell.qml
import QtQuick
import Quickshell
import qs.modules.bar

ShellRoot {
    Variants {
        model: Quickshell.screens
        delegate: PanelWindow {
            property var modelData        // BẮT BUỘC từ 0.3.x
            screen: modelData
            anchors { top: true; left: true; right: true }
            implicitHeight: 36
            exclusiveZone: implicitHeight
            exclusionMode: ExclusionMode.Auto
            color: "transparent"
            Bar { anchors.fill: parent }
        }
    }
}
```

### 1.5. Layout bar — quyết định tường minh về chỗ LỆCH so với waybar hiện tại

Waybar hiện tại (đã đọc `config.jsonc`):

```
left  : custom/menu | hyprland/workspaces#pacman | mpris | group/notify | tray
center: clock
right : group/mobo_drawer | group/audio
```

Bản v1 của lộ trình tự ý dời `tray` sang phải và thêm Power pill — không nói gì, nên khi bạn so trực tiếp cạnh waybar ở Phase 1 sẽ thấy "sai". **Quyết định v2:**

| Phía | Waybar hôm nay | Natsu-Shell | Lệch? |
|---|---|---|---|
| Trái | menu, workspaces, mpris, notify, tray | **Launcher, Workspaces, (Mpris P3), (DotUpdate P3), Tray** | Giữ nguyên thứ tự. Tray ở **TRÁI** như waybar, không dời sang phải. |
| Giữa | clock | clock | Giống |
| Phải | mobo_drawer, audio | **Volume, Mic, Power (P4)** | `group/audio` = pulseaudio + mic → tách thành 2 pill Volume + Mic. `group/mobo_drawer` **chưa có** (xem 4/Phase 6). `Power` là **thứ duy nhất được thêm**. |

- **Power pill là thay đổi có chủ ý duy nhất** so với waybar, đặt cuối bên phải, có chủ từ Phase 4.
- **Nhóm notify** (waybar có, nhưng **đang ẩn**: `custom/swaync` có `exec-if: which swaync-client` mà swaync chưa cài → hôm nay nhóm này chỉ hiện 1 icon tĩnh `custom/dot_update`). Quyết định: **không làm pill đếm notification** — xem mục 4 và Phase 6. Chỉ giữ `DotUpdate.qml` (pill tĩnh, ~10 dòng, không data source) ở Phase 3.
- **Bắt buộc ghi vào README** một dòng: "Layout ≠ waybar ở chỗ Power pill (mới) và nhóm notify (ẩn)" để lần sau so sánh không bất ngờ.

---

## 2. Design System "Half Moon" — giá trị code thẳng vào Theme.qml

Nguồn chân thực: `/home/natsu/dotfiles/waybar/.config/waybar/style.css` (**Half Moon** — KHÔNG phải Catppuccin; `style/catppuccin-themes/latte.css` là leftover, bỏ qua). Đồng bộ với `hypr/.config/hypr/colors.lua`.

### 2.1. Palette (mỗi dòng = 1 `readonly property color` trong Theme.qml)

```qml
// Surface
readonly property color bg:       "#0F1419"   // nền mọi pill, mọi surface
readonly property color fg:       "#E6E1CF"    // chữ mặc định (kem)
readonly property color fgAlt:    "#F3F4F5"    // chữ trắng ấm (module trung tính)
readonly property color gray:     "#3A3F4A"    // inactive / border

// Accent ngữ nghĩa (map đúng như waybar)
readonly property color amber:    "#E6B673"    // clock, temperature
readonly property color lime:     "#B8CC52"    // disk, nightlight
readonly property color blue:     "#59C2FF"    // volume, network-alt
readonly property color purple:   "#D2A6FF"    // power menu, tooltip border
readonly property color teal:     "#95E6CB"    // notification, gradient đầu
readonly property color red:      "#F07178"    // battery, backlight
readonly property color orange:   "#FF8F40"    // network
readonly property color critical: "#F53C3C"    // battery critical

// Signature gradient — linh hồn thiết kế, khớp active_border 45° của Hyprland
readonly property list<color> gradient: [teal, blue, purple]  // 45deg #95E6CB → #59C2FF → #D2A6FF
```

**Quy tắc accent**: tối đa 1 accent cho 1 pill theo semantic. Gradient CHỈ cho element "active/nút bấm chính" (workspace active, launcher button) — không tràn lan.

**Bar nổi lơ lửng**: cửa sổ bar trong suốt hoàn toàn (`color: "transparent"`), spacing 3, margin top 3, left/right 8 — chỉ các viên pill `#0F1419` nổi trên wallpaper, KHÔNG có dải nền liền khối.

### 2.2. Typography

```qml
readonly property string fontFamily: "JetBrainsMono Nerd Font"
readonly property int    fontBarSize:  12     // ~97% gốc
readonly property int    fontLabelSize: 10
readonly property int    fontPopupTitle: 16
readonly property int    fontBody: 13
```

- Weight: bold. Chỉ 1 font duy nhất cho toàn shell.
- Clock dùng ký tự monospace → không giật layout khi đổi giờ.
- `font-feature-settings '"zero","ss01".."cv31"'` của CSS **không port trực tiếp được sang QML** — chấp nhận bỏ hoặc dùng font hinting mặc định; không tạo hạ tầng riêng cho việc này.

### 2.3. Spacing & Radius

```qml
readonly property int pillH:       26     // height pill module (giữ từ Theme.qml cũ)
readonly property int padX:        15     // padding ngang (2px dọc)
readonly property int spacingPill: 3
readonly property int marginX:     8
readonly property int marginTop:   3
readonly property int radiusPill:  50     // viên thuốc đầy đủ
readonly property int radiusItem:  15     // workspace button
readonly property int radiusPopup: 10     // khớp decoration.rounding=10 của Hyprland
readonly property int osdInset:    5      // khớp gaps_in Hyprland — overlay inset ≥5px
readonly property int sliderW:     80
readonly property int sliderH:     5
```

**Quy tắc HiDPI/scale (bổ sung — v1 thiếu)**: mọi số ở trên là **logical pixel**, không nhân với scale thủ công. Hyprland scale output theo nguyên (scale 1/2), Qt tự scale surface; radius/spacing/pillH phải lấy từ Theme, **không hardcode số pixels rải trong module**, nếu không monitor scale ≠ 1 sẽ lệch hình. Tiêu chí kiểm được ở Phase 1 (xem dưới).

Chi tiết "đóng nắp hộp" đặc trưng: bo góc bất đối xứng hai đầu bar — pill đầu bên trái `radius 0/15/50/0`, pill cuối bên phải `15/0/0/50`, margin 5. QML 0.3.0+ hỗ trợ radius từng góc qua `RegionShape`/Rectangle — nhưng giai đoạn đầu chấp nhận radius đều, chỉ thêm khi đạt Phase bar hoàn chỉnh.

Tooltip spec: nền `#0F1419`, viền 1px `#D2A6FF`, radius 10, chữ `#F3F4F5`.

Popup/OSD surface: nền `rgba(15,20,25,0.88)` + blur nhẹ (khớp blur passes=1 size=3 của Hyprland; glass alpha ~0.78 đồng bộ foot.ini). Shadow: `#1A1A1A` opacity ~0.93 (0xee1a1a1a), blur 16-20px.

### 2.4. Motion tokens (đồng bộ với looknfeel.lua của Hyprland)

```qml
// 3 curve chuẩn hóa
readonly property string springPop:  "cubic-bezier(.55,-0.68,.48,1.682)"  // curve user ĐANG dùng ở workspace button
readonly property string easeOut:    "cubic-bezier(.23,1,.32,1)"          // = easeOutQuint, khớp layersIn
readonly property string fade:       "cubic-bezier(.5,.5,.75,1)"          // = almostLinear

// Duration 4 bậc cố định
readonly property int durMicro:    130    // hover, đổi màu
readonly property int durStandard: 250    // tooltip, pill expand, OSD
readonly property int durSurface:  300    // launcher, calendar slide
// Dismiss luôn nhanh hơn open ~30% (gương layersOut 1.5 vs layersIn 4 của Hyprland)

readonly property real animationScale: 1.0   // nhân vào mọi duration để tắt animation hàng loạt
```

**Khi nào dùng curve nào**:
- `springPop` (overshoot): CHỈ cho element nhỏ có "đàn hồi" — workspace pill scale, nút bấm. Khớp spring "easy" của windows (mass 1, stiffness 238).
- `easeOutQuint`: mọi thứ dịch chuyển vị trí/cỡ popup. Overshoot trên bề mặt lớn nhìn rẻ tiền.
- `fade`: chỉ cho opacity. KHÔNG BAO GIỜ spring cho opacity.

### 2.5. Spec từng module bar (dịch từ style.css + Modules/ của waybar)

Cột "Phase" chốt luôn module này thuộc pha nào; dòng có Phase = "—" nghĩa là **KHÔNG làm**, ghi để bảng spec không gây hiểu "chắc ở đâu đó có".

| Module | Phase | Màu accent | Đặc tả |
|---|---|---|---|
| Launcher pill | P2 | gradient 45°, chữ `#0F1419` | điểm nhấn đặc trưng; thay Menu.qml cũ |
| Workspaces | P1 | gradient teal→blue→purple | 5 workspace persistent; icon 󰮯 (active, size 12) / 󰊠 (default); nút radius 15, opacity 0.5→0.8 hover→1.0 active; active min-width 40px; transition 300ms `springPop` |
| Clock | P1 | `#B8CC52` lime | HH:mm:ss; tooltip lịch khi click (Phase 4) |
| Volume (sink) | P2 | `#59C2FF` | icon 4 mức + mute 󰖁; scroll 5%; popup mixer (P6) |
| **Mic (source)** | P2 | `#59C2FF` | Pill mute micro. Waybar có `pulseaudio#microphone` trong `group/audio` (toggle-mic, scroll ±5, tooltip `{source_desc} | {source_volume}%`). Quickshell: cùng 1 `services/Audio.qml` đọc `Pipewire.defaultSource.audio` → gần như miễn phí. Icon: 󰍬 / 󰍭 mute |
| Battery | P2 | `#F07178` | states 95/30/15; icons 󰂎..󰁹; blink critical. **Chỉ hiện khi UPower có device** — máy này là desktop RTX 5060 Ti, không có battery → có thể không bao giờ hiện; viết nó vì port, không vì thấy |
| MPRIS | P3 | `#F07178` | hiện khi có player, Loader active/false |
| Tray | P3 | `#E6E1CF` | icon-size 20 (waybar đặt 20), qua `Quickshell.Widgets.IconImage` |
| DotUpdate | P3 | `fg` | pill tĩnh 󰁈, on-click `DotsUpdate.sh` (script đã verify tồn tại). Không poll, không data |
| Power | P4 | `#D2A6FF` | pill bo `15/0/0/50`; popup menu qua Wlogout.sh hoặc hyprctl |
| ~~mobo_drawer~~ | **P6** | amber/lime/blue | xem quyết định riêng ở Phase 6 |
| ~~Network~~ | **—** | — | **KHÔNG làm.** Module `Quickshell.Networking` CÓ tồn tại trong bản cài, nhưng waybar của bạn không bật network ở bất kỳ phía nào → port vào là thêm tính năng không ai yêu cầu. Ghi ở đây để bảng spec không mập mờ. |
| ~~pill notification~~ | **—** | — | **KHÔNG làm**, xem Phase 6 (swaync chưa cài; dunst là daemon thật) |

---

## 3. Quy tắc hiệu năng (QUY TẮC CỨNG khi code)

1. **Bar phải "chết" về CPU khi idle.** Không Timer tick hàng giây. Clock: 1 Timer interval tính đến phút kế tiếp (hoặc SystemClock + Interval 60s), không chạy mỗi 1s. Volume/Mic/Battery/Workspaces đều signal-driven (Pipewire/UPower/Hyprland tự emit change) — **không poll, không Process định kỳ**. Mục tiêu: CPU idle ~0%, khác hẳn waybar vốn exec lệnh định kỳ.
   - **Ngoại lệ duy nhất được phép có Timer**: `mobo_drawer` ở Phase 6, và Timer đó **chỉ được sống khi drawer đang mở** (xem Phase 6). Đây là quyết định có chủ đích, không phải lỗ rò mặc định.
2. **Binding mỗi property chỉ depend đúng 1 nguồn.** Gom binding lồng nhau (vd đọc `Hyprland.focusedWorkspace.toplevels` nhiều lần trong 1 delegate) vào 1 property trung gian.
3. **Icon dùng `Quickshell.Widgets.IconImage`** (tự cache theo size); đặt `sourceSize` rõ ràng 16-22px, không scale lại mỗi frame. Icon tray: kiểm tra SNI extension của Hyprland hoạt động với app user dùng TRƯỚC khi cam kết tính năng.
4. **Repeater cho danh sách nhỏ cố định** (workspaces ~5-10, tray) — rẻ, không frame trống. **LazyLoader/`Loader { active: false }`** cho popup/menu — chỉ instantiate khi mở.
5. **Blur là thứ đắt nhất**: blur CHỈ popup/overlay. Bar không blur không shadow — pill đặc `#0F1419` đủ nổi. Hyprland đã blur ở compositor level; đừng làm lại trong QML cho bar.
6. **Bo góc vẽ trong QML** (Rectangle.radius/Shape) — rẻ. Region mask cả cửa sổ layer chỉ khi thật sự cần.
7. **exclusiveZone + implicitHeight 36px**: đừng kéo cửa sổ full-screen trong suốt cho bar (overdraw phí GPU). Popup mới được phép overlay.
8. **Chỉ animate 3 thứ GPU-friendly**: transform (translate/scale), opacity, color. Tránh animate width/height/radius trong hot path (re-layout mỗi frame); workspace active min-width 40px thì animate qua `transform scaleX` + transformOrigin, hoặc snap kích thước + animate màu/opacity.
9. **Giới hạn ≤ 3-4 phần tử animate đồng thời**; OSD/tooltip không bao giờ blur. Mục tiêu < 4ms/frame khi 2 popup cùng mở.
10. **Không có continuous animation trên bar** khi idle — bỏ hẳn idea shimmer gradient chạy liên tục kiểu `@keyframes` trong style.css.
11. **IPC Hyprland**: đọc property của singleton (tự theo event socket); `dispatch()` chỉ cho hành động (activate workspace). Không gọi `refreshToplevels()` polling. Hyprland 0.57 + Quickshell 0.3.2: workspace address format mới đã support sẵn.
12. **Vòng đời object**: mỗi delegate tạo Timer/Process tự huỷ khi destruction (QML tự làm với object con — đừng để ở global scope). Pipewire node quản lý bằng `PwObjectTracker`.

### Pitfalls phải nhớ (checklist trước mỗi lần commit)

- [ ] Delegate Variants có `property var modelData`?
- [ ] Import kiểu `qs.xxx`, không phải `../`?
- [ ] Binding có giả định `Hyprland.activeToplevel`/screen khác null không?
- [ ] Có hardcode số pixel ngoài Theme.qml không? (giết kiểm tra HiDPI)
- [ ] State cần giữ qua reload → `PersistentProperties` (chỉ khi thật sự cần).
- [ ] Code copy từ guide mạng có phải cho 0.2.x không (`layer: "background"`, `Pipewire.ready` cũ...)?

---

## 4. Lộ trình Phase — mỗi phase cho ra thứ chạy được + nghiệm thu ĐO ĐƯỢC

> **Cách đo chung dùng lại nhiều lần** (thay cho các tiêu chí vô nghĩa ở bản v1):
> - **CPU/RAM**: máy **không có `pidstat`** (sysstat chưa cài). Dùng `top -b -n 1 -p $(pgrep -f "quickshell -c natsu-shell") | tail -1` lấy `%CPU`/`RES`, hoặc `ps -o %cpu,rss= -p <pid>`. Lấy PID bằng `quickshell list --all`.
> - **Frame/render**: chạy `QSG_RENDER_TIMING=1 quickshell -c natsu-shell 2> /tmp/qt.log`. Đây là biến chuẩn của Qt Quick (qsgrenderloop) — nó in `render times (last frame): <số> ms` xuống stderr. Đọc: p95 của các dòng khi đang animate phải < 16.6ms. **KHÔNG có env var `QT_QUICK_BENCHMARK_FPS`** (bản v1 viết sai) và **`hyprctl` không đo frame drop** — bỏ cả hai khỏi tiêu chí.
> - **Độ trễ tương tác**: dùng proxy quan sát được, không hứa con số ms không đo nổi (chi tiết từng phase).

### Phase 0 — Khởi tạo (nửa ngày)

**Việc**: tạo `shell.qml`, `qmldir`, `Theme.qml` (port nguyên palette từ `Theme.qml` cũ của user + bổ sung token gradient/radius/motion ở Section 2), `modules/common/Pill.qml`, symlink:

```bash
ln -s ~/Natsu-Shell ~/.config/quickshell/natsu-shell
```

Bar rỗng chỉ có nền trong suốt.

**Lệnh chạy đúng** (bản v1 ghi "quickshell chạy từ Natsu-Shell" — mơ hồ, sẽ kẹt ngay bước đầu):

```bash
# quickshell tìm config theo TÊN THƯ MỤC CON trong ~/.config/quickshell, không theo cwd.
# Chạy trần `quickshell` khi chưa có ~/.config/quickshell/shell.qml sẽ báo không tìm thấy. Hai lệnh đúng:
quickshell -c natsu-shell 2>&1 | tee /tmp/qs.log     # theo tên symlink
quickshell -p ~/Natsu-Shell 2>&1 | tee /tmp/qs.log   # theo đường dẫn (không cần symlink)
```

**Nghiệm thu**:
- [ ] `quickshell -c natsu-shell` chạy, `/tmp/qs.log` **rỗng** (không warning QML, không "Unable to assign").
- [ ] **Verify exclusiveZone bằng số, không bằng mắt**: maximize một app, rồi
      `hyprctl activewindow -j | jq -r '.size[1]'` phải bằng `hyprctl monitors -j | jq -r '.[0].height'` **trừ 36** (trừ thêm gaps theo cấu hình hiện tại). Nếu bằng đúng chiều cao màn hình → exclusiveZone chưa ăn, sửa `exclusionMode`.
- [ ] `quickshell list --all` thấy instance với config path trỏ đúng `~/Natsu-Shell` (xác nhận symlink id hoạt động).

### Phase 1 — Bar + Clock + Workspaces (1-2 ngày) — *mặt tiền*

**Việc**: `services/Clock.qml` + `modules/bar/Clock.qml` (Timer đến phút kế), `Workspaces.qml` (Repeater + `Hyprland.workspaces`, icon pacman 󰮯/󰊠, gradient active, springPop 300ms, min-width 40), `Bar.qml` (RowLayout theo **1.5**: left = Launcher placeholder? KHÔNG — Phase 1 chưa có launcher; **Phase 1 bar = Workspaces | spacer | Clock | spacer | Volume-placeholder?** cũng không. **Phase 1 thật sự: Workspaces (trái) | Clock (giữa)**). So sánh trực tiếp cạnh waybar đang chạy — **chấp nhận biết trước là lệch**: waybar còn có menu/mpris/notify/tray bên trái và mobo/audio bên phải, những thứ đó thuộc Phase 2-4. Đừng sửa layout theo kiểu so sánh tức thời.

**Nghiệm thu (đo được)**:
- [ ] 5 workspace hiện, click chuyển workspace đúng (`Hyprland.dispatch("workspace N")`), icon + gradient + animation đúng spec.
- [ ] Clock không giật layout; đổi phút chỉ cập nhật đúng 1 lần. Kiểm: `grep -c "Timer" services/Clock.qml` ≤ 1 và interval ≥ 30000.
- [ ] **CPU idle**: `top -b -n 1` trên PID quickshell, chạy 5 phút không thao tác → `%CPU` trung bình **< 1%** (top làm tròn nên 0.0 là bình thường; đây là bằng chứng kiến trúc signal-driven đúng).
- [ ] **Animation không drop frame**: `QSG_RENDER_TIMING=1 quickshell -c natsu-shell 2> /tmp/qt.log`, bấm liên tục chuyển workspace ~20 lần trong lúc log, rồi `grep -o '[0-9.]*ms' /tmp/qt.log | sort -n | tail -5` → **không có frame nào > 16.6ms** trong khoảng đang animate. (Bản v1 ghi "quan sát bằng mắt + hyprctl" — hyprctl không đo cái này.)
- [ ] **HiDPI**: chạy `QT_SCALE_FACTOR=1.5 quickshell -c natsu-shell` (hoặc bật scale ≠ 1 trên monitor thứ 2) → pill cao 26 logical px, radius/padding/spacing **tỉ lệ đúng**, chữ không bị cắt. Nếu có số pixel hardcode ngoài Theme.qml là lộ ngay ở bước này.
- [ ] RAM: `ps -o rss= -p <pid>` **< 200MB** (Qt6 runtime + QML scene 1 bar; đây là mức thực tế, đừng hứa 150MB vì QtQuick scene baseline đã hơn).

### Phase 2 — Volume + Mic + Battery + Pill launcher (1-2 ngày)

**Việc**: `services/Audio.qml` (**cả `defaultSink` lẫn `defaultSource`**), `modules/bar/Volume.qml`, `modules/bar/Mic.qml` (pill mute micro — có thật ở `group/audio` của bạn), `services/Battery.qml` (UPower, icon theo state 95/30/15, blink critical), Pill launcher gradient (thay Menu.qml cũ — gọi `Quickshell.execDetached` hoặc Process cho `rofi -show drun ...` như wiring cũ). Sửa 2 bug của bản cũ: Menu/Power chữ đỏ trên nền đỏ (Text color phải là Theme.bg, không phải parent.color); xoá Audio.qml trùng lặp + Battery mồ côi (không port — viết mới theo service pattern).

**Nghiệm thu**:
- [ ] **Volume đổi từ app khác/pím chuột** (`wpctl set-volume @DEFAULT_AUDIO_SINK@ 10%-`): pill đổi icon **ngay khi lệnh trả về**, không cần click/focus vào bar. Proxy đo được thay cho "< 100ms" vô căn cứ: chạy `QSG_RENDER_TIMING=1`, spam `wpctl set-volume` **20 lần trong 1 giây**, kiểm 20 frame tương ứng đều có render time ≤ 16.6ms → dữ liệu không bị dồn/trễ qua timer. Kèm proxy cấu trúc: `grep -c Timer modules/bar/Volume.qml` **= 0** (không timer ⇒ không thể trễ theo chu kỳ).
- [ ] **Scroll trên pill**: icon/OSD đổi **cùng lần render mà phím scroll đang giữ** (nhìn ở 60fps: marker đổi khi chuột chưa thả), ±5% mỗi nấc.
- [ ] **Mic**: `wpctl set-mute @DEFAULT_AUDIO_SINK@` và `@DEFAULT_AUDIO_SOURCE@` độc lập — pill Volume và pill Mic không ăn hi nhau; click pill Mic toggle mute đúng; scroll pill Mic đổi ±5%.
- [ ] Rút sạc/plug sạc (nếu có) icon + màu đổi đúng state.
- [ ] Battery critical blink chạy đúng steps như waybar (animation CSS → QML `SequentialAnimation` + `NumberAnimation loops`).
- [ ] Nút launcher mở được app; chữ trên gradient đọc được (contrast #0F1419 trên teal/blue/purple).
- [ ] CPU idle vẫn < 1% sau khi thêm module (đo lại bằng `top -b`).

### Phase 3 — Tray + DotUpdate + hover states + polish (1-2 ngày)

**Việc**: `Tray.qml` (`Quickshell.Services.SystemTray.items` + IconImage; **kiểm tra SNI trước** — nếu icon app user không hiện qua SNI thì ghi nhận và bỏ, không debug vô hạn), `DotUpdate.qml` (pill tĩnh gọi `DotsUpdate.sh` — script đã verify tồn tại), hover state dùng `durMicro` cho mọi pill, tooltip cơ bản (nền #0F1419, viền 1px purple, radius 10), bo góc bất đối xứng hai đầu bar, MPRIS pill (Services.Mpris — hiện khi có player, màu red, hiện/ẩn bằng Loader).

**Nghiệm thu**:
- [ ] Tray item click được, icon hiện đúng size (waybar đang đặt `icon-size: 20`) không scale mờ. (Nếu SNI không hoạt động với app cụ thể: ghi vào README, không blocker.)
- [ ] **Hover không flicker và không "bền lâu hơn cả người"**: proxy đo được thay cho "≤150ms" — (a) `grep` thấy hover dùng đúng `Theme.durMicro` (130ms), không có số rời; (b) di chuột vào rồi ra **nhanh hơn 130ms** pill phải quay về trạng thái cũ mà không lệch màu giữa chừng; (c) chuột đứng yên trên pill → CPU idle vẫn < 1% (transition kết thúc, không còn việc gì để làm).
- [ ] MPRIS: mở app phát nhạc → pill hiện trong 1s, play/pause toggle đúng.
- [ ] Bar trên 2 màn hình (nếu có) hoặc giả lập bằng reload không crash.
- [ ] **Hot reload test**: sửa 1 file QML khi đang chạy → reload sạch, không leak (quan sát `ps -o rss=` không tăng dần qua 10 lần reload).

### Phase 4 — Popup layer: OSD + Calendar + Power menu (2-3 ngày)

**Việc**: cấu trúc mở rộng có kiểm soát — thêm `modules/popup/` hoặc dùng Loader inline trong module cha:
- **OSD volume**: `Connections { target: Audio.sink?.audio; function onVolumeChanged() { trigger() } }` + Timer auto-hide 1.5s + `Loader { active: ... }` PanelWindow (pattern end4 — Loader inactive không tốn gì). Slider 80×5px track #6E6A86 highlight accent.
  - **Brightness OSD: LOẠI BỎ khỏi lộ trình.** Đã kiểm trên máy: `/sys/class/backlight/` **rỗng**, `brightnessctl` **không được cài**, trong khi `hypr/keybinds.lua:53-54` vẫn bind `XF86MonBrightness*` gọi `brightnessctl` → 2 phím đó hiện tại vốn đã chết. Đây là máy bàn (RTX 5060 Ti), sáng màn hình chỉnh bằng nút monitor. Nếu sau này cắm laptop hoặc cài `brightnessctl`, brightness OSD là việc riêng, không nhét vào Phase 4. (Ghi nhận để bạn biết keybind brightness đang trỏ vào tool không tồn tại — lộ trình này không sửa dotfiles của bạn.)
- **Calendar dropdown**: click clock → panel lịch hiện xuống, inset 5px, nền rgba(15,20,25,0.88) + blur, radius 10, easeOutQuint 300ms vào / ~200ms ra.
- **Power menu**: popup thay vì modal, nút gradient, action qua Wlogout.sh/hyprctl (script đã verify tồn tại ở `hypr/.config/hypr/scripts/`; nhiều script khác trong ModulesCustom vẫn tham chiếu file thiếu — kiểm trước khi hardcode). **Power pill xuất hiện từ phase này.**

**Nghiệm thu**:
- [ ] OSD hiện khi đổi volume từ phím cứng, tự ẩn sau ~1.5s, không blur (đúng rule).
- [ ] Calendar mở/đóng **đo được 60fps**: `QSG_RENDER_TIMING=1`, mở/đóng popup 10 lần, mọi frame trong khoảng đó ≤ 16.6ms.Popup không chiếm focus bar sai (test HyprlandFocusGrab nếu popup có input).
- [ ] Power menu shutdown/reboot/logout/suspend chạy đúng lệnh.
- [ ] **Frame budget khi 2 popup cùng mở**: `QSG_RENDER_TIMING=1` + mở OSD và Calendar cùng lúc → p95 render ≤ 16.6ms.
- [ ] RAM tăng thêm khi mở popup rồi đóng < 10MB (không leak Loader) — đo `ps -o rss=` trước/sau 10 lần mở-đóng.

### Phase 5 — IPC + GlobalShortcut + chuyển giao từ waybar (1 ngày)

**Việc**:
- `IpcHandler` cho OSD toggle + `GlobalShortcut` nếu cần — cùng 1 hàm, 2 đường expose (pattern end4, không tự chế giao thức).
  - **Lệnh gọi đúng** (bản v1 dùng `quickshell msg` — đã deprecated, đã kiểm trong `quickshell --help`):
    ```bash
    quickshell ipc call -c natsu-shell osd toggle
    # `osd` là `target` trong IpcHandler { target: "osd"; function toggle() {...} }
    # kiểm tra target đang có: quickshell ipc show
    ```
  - Hyprland keybind: `hl.dispatch.exec_cmd("quickshell ipc call -c natsu-shell osd toggle")`.
- Thay `waybar` trong `autostart.lua` bằng quickshell; tắt waybar service. Waybar config CÒN NGUYÊN VẸN trong dotfiles làm tài liệu tham chiếu thẩm mỹ — không xoá.
- README.md của Natsu-Shell: cách chạy, screenshot, ghi công tham chiếu, **và dòng ghi layout lệch so với waybar** (Power pill mới, nhóm notify ẩn) theo 1.5.

**Nghiệm thu**:
- [ ] `quickshell ipc call -c natsu-shell osd toggle` từ terminal mở OSD; keybind hyprland cũng mở được.
- [ ] Logout/login: bar tự khởi động cùng session Hyprland, không cần chạy tay.
- [ ] Waybar dừng hoàn toàn, không còn 2 bar chồng nhau (`pgrep -a waybar` rỗng).
- [ ] Toàn bộ tiêu chí phase 1-3 vẫn đạt sau khi chuyển giao (đo lại CPU/RAM bằng `top -b` / `ps`).

### Phase 6 (tùy chọn, sau khi bar chắc tay) — mở rộng có chọn lọc

Chỉ làm cái gì dùng thật, mỗi cái 1 mục tự chạy được:

**6.1 — mobo_drawer (temperature/cpu/memory/disk) — QUYẾT ĐỊNH CÓ CHỦ ĐÍCH, v1 bỏ sót hoàn toàn.**

Bạn **đang bật** `group/mobo_drawer` ở modules-right (`ModulesGroups`: drawer transition 500ms, children-class `cpu`, modules = temperature, cpu, memory, disk). Đây là tính năng thật trên bar bạn ưng, nên không thể im lặng bỏ. Nhưng đây cũng là **module duy nhất trong cả shell không có nguồn signal-driven** — Quickshell 0.3.2 không có API cho CPU%/RAM/disk; waybar cũng phải poll (`"interval": 10` cho temperature, mặc định 1s cho cpu). Đưa nó vào Phase 1-5 là phá cam kết "0% CPU idle" của toàn bộ kiến trúc.

**Quyết định: xếp cuối cùng (Phase 6, mục đầu), và làm theo bản "drawer-gated" để chi phí bằng 0 khi idle:**
- Pill thu gọn: **icon tĩnh + màu**, KHÔNG hiển thị số khi đóng. → Đây là thay đổi hành vi so với waybar (waybar để số luôn lộ ra). Nói rõ để bạn chọn: giữ số thường trực = chấp nhận Timer chạy thường trực, vi phạm quy tắc #1.
- Khi drawer **mở**: 1 Timer (interval 2s, không nhanh hơn waybar) **chỉ tồn tại khi mở** (`Timer.running: drawerOpen`), mỗi lần đọc **1 Process duy nhất** gộp nhiều nguồn bằng `sh -c` thay vì 4 module poll riêng. Đóng drawer → `running: false` → 0 chi phí.
- Nguồn đọc (đã kiểm trên máy): nhiệt độ **KHÔNG lấy hwmon1** — `hwmon1` là **nvme**, còn CPU là `hwmon5 = coretemp` (`/sys/class/hwmon/hwmon5/temp1_input`). Waybar hiện cấu hình `hwmon1/temp1_input` tức là đang hiện **nhiệt SSD, không phải CPU** — khi port thì sửa lại cho đúng ý bạn muốn (hoặc lấy cả hai). RAM: `/proc/meminfo`. Disk: `/proc/self/mountinfo` + sysfs stat, hoặc giữ `df` trong cùng Process.
- **Nếu bạn không muốn đánh đổi "icon tĩnh khi đóng"**: thì đây là lúc nói "thôi bỏ mobo_drawer" — cũng là một quyết định hợp lệ, ghi vào README. Điều không được phép là để nó lơ lửng không ai quyết.

**6.2 — pill/notification: KHÔNG làm, kèm gate cụ thể (v1 thiếu).**

Đã kiểm trên máy:
- **swaync KHÔNG cài** (`swaync-client` không tồn tại) → `custom/swaync` trong `ModulesCustom` có `"exec-if": "which swaync-client"` nên **hôm nay vốn đang ẩn**. Nghĩa là pill notification waybar của bạn hiện tại **không hiển thị gì cả**; nhóm `group/notify` chỉ còn icon tĩnh `custom/dot_update` (đã đưa lên Phase 3).
- **Daemon thông báo thật đang chạy là `dunst`** (PID 1461, dbus-activated qua `org.knopwob.dunst.service`).

Vì vậy:
- **Pill đếm/trạng thái notification (DND, số pending)**: out-of-scope. Nguồn dữ liệu "số notification đang chờ" **chỉ tồn tại nếu chính shell là notification daemon**; không có API đọc số notification của dunst từ Quickshell. Làm pill này = phải thay daemon, tức là một việc cấp desktop, không phải cấp bar.
- **Gate chống double-notification cho toast QML**: `NotificationServer` của Quickshell nhận `org.freedesktop.Notifications` trên session bus. **Với dunst đang giữ tên đó, NotificationServer sẽ không thắng được tên và toast sẽ im lặng không hiện** (hoặc hiện sai chỗ). Nên điều kiện tiên quyết của bất kỳ toast nào là: **mask dbus service + user service của dunst trước**, và chấp nhận mất cấu hình dunst hiện tại. Đó là đánh đổi cấp hệ thống.
- **Quyết định mặc định: giữ dunst, KHÔNG làm toast.** Nếu sau này bạn muốn toast trong shell, đó là một phase riêng có tên ("thay notification daemon"), có điều kiện nghiệm thu riêng: `busctl --user list | grep org.freedesktop.Notifications` phải thấy quickshell, không phải dunst.

**6.3 — Audio mixer popup** (click Volume → danh sách sink/source, slider per-app).

**6.4 — Launcher QML thay rofi** (search box + grid kết quả) — end4 chứng minh khả thi; rofi của user đang trống nên không có theme cũ phải tôn trọng, nhưng chỉ làm khi bar + OSD ổn định.

**KHÔNG làm** (danh sách tường minh, kể cả những thứ dễ bị hiểu là "chắc có ở đâu đó"):
- **Network pill** — module `Quickshell.Networking` có thật trong bản cài, nhưng waybar của bạn không bật → không port.
- **pill notification / toast** — xem 6.2.
- **OSD brightness** — không có thiết bị sáng trên máy này, xem Phase 4.
- Lock screen (rủi ro cao, làm sau cùng nếu bao giờ), wallpaper picker trong shell (0.3.2 không có module — để script riêng), settings app, "panel family" kiểu end4, widget library, translations.

---

## 5. Tái sử dụng từ dotfiles — chuyển gì, bỏ gì

### CHUYỂN SANG (port có chọn lọc, viết lại QML theo kiến trúc mới)

| Từ dotfiles | Đi đâu | Ghi chú |
|---|---|---|
| `Theme.qml` (palette Half-Moon, pillH 26, padX 15) | `Theme.qml` mới + token gradient/radius/motion Section 2 | Port giá trị, bổ sung token thiếu |
| `Pill.qml` (radius 50, default property alias content) | `modules/common/Pill.qml` | Giữ nguyên tinh thần — linh kiện nền |
| `shell.qml` (ShellRoot + Variants + `property var modelData`) | `shell.qml` mới | Pattern đã verify chạy được 0.3.2 |
| `Bar.qml` (margin 8/3, spacing 3, spacer fillWidth) | `modules/bar/Bar.qml` | Giữ hệ float spacing |
| Wiring `Pipewire.defaultAudioSink`, `Hyprland.dispatch("workspace")`, `Process` gọi rofi/Wlogout.sh/DotsUpdate.sh | services/Audio + Workspaces + launcher + DotUpdate | Bản cũ viết đúng phần này |
| `pulseaudio#microphone` (toggle-mic, scroll ±5, tooltip `{source_desc}`) | `modules/bar/Mic.qml` + `Pipewire.defaultSource` trong services/Audio | v1 bỏ sót; đây là nửa còn lại của `group/audio` |
| `Clock.qml` pattern (Timer + Pill bọc ngoài Item wrapper) | Clock module | Bài học cấu trúc đúng (Timer không phải QQuickItem) |
| **Giá trị thiết kế** từ `waybar/style.css` + `Modules/`, `ModulesWorkspaces/`, `ModulesGroups/` | Spec Section 2 + hành vi module | **Chỉ lấy GIÁ TRỊ** (màu, spacing, hình dạng, hành vi) — tự viết code QML |

### BỎ / KHÔNG MANG SANG

- `modules/bar/Audio.qml` (trùng Volume.qml, dead code) — viết lại trong `services/`.
- Bug chữ đỏ-nền-red ở Menu/Power — sửa bằng cách viết mới đúng contrast.
- Import style `../common` lẫn lộn.
- `style/catppuccin-themes/latte.css` — leftover, palette thật là Half Moon.
- Palette Catppuccin trong CLAUDE.md của dotfiles — lỗi thời, lấy màu từ style.css/colors.lua.
- `group/notify` + `custom/swaync` — không port (xem 6.2). Giữ `custom/dot_update` thành pill tĩnh.
- Cấu hình temperature trỏ `hwmon1` của waybar — **đang trỏ nhầm sang NVMe**; nếu port mobo_drawer ở P6 thì trỏ lại `hwmon5` (coretemp) hoặc chủ đích chọn cái bạn muốn xem.
- Toàn bộ concept end4 quá cỡ: panel family, Appearance Material 3, 100 widgets, 62 services, config JSON động, translations, assets 600 SVG.

### Vấn đề pháp lý (LICENSE)

Style waybar + module bank phái sinh từ **JaKooLit/Hyprland-Dots GPL-3.0** (ghi trong CREDITS.md của dotfiles). Natsu-Shell là repo mới có LICENSE riêng → khi reuse **chỉ lấy giá trị thiết kế (màu, spacing, hình dạng, hành vi), tự viết code QML**, không copy nguyên file GPL nếu muốn giữ cấp phép khác. Ghi công tham chiếu trong README.

---

## 6. Giới hạn thực tế (không hứa thứ quickshell không làm được)

1. **Quickshell 0.3.2 không có wallpaper engine** — mọi thứ trong shell là bar + popup/overlay. Wallpaper để script riêng.
2. **`font-feature-settings` không port được** sang QML — chấp nhận mất zero-gạch-cross stylistic sets, không tạo workaround hạ tầng.
3. **Tray SNI phụ thuộc cấu hình Hyprland + app** — verify sớm ở Phase 3; nếu không được thì bỏ module, không cam kết trước.
4. **RAM baseline Qt6 + QML scene**: hứa "RAM tăng thêm mỗi module < 20MB", không hứa con số tuyệt đối thấp cho process.
5. **CPU 0% idle là khả thi** nhờ signal-driven, nhưng chỉ có **1 ngoại lệ được phép có Timer** (mobo_drawer P6, drawer-gated) — và phải đo thực tế bằng `top -b` (máy này không có `pidstat`), không tin lý thuyết.
6. **Symlink path là shell id** (0.3.0+ không canonicalize) — đổi tên symlink giữa chừng = mất state; làm đúng 1 lần từ đầu. Chạy bằng `quickshell -c natsu-shell` hoặc `-p ~/Natsu-Shell`, không chạy trần.
7. **1 người làm**: mỗi phase ~1-2 ngày part-time là realistic; Phase 6 là "nếu còn muốn", không phải commitment.
8. **Không đo được thì đừng hứa số.** Mọi tiêu chí trong lộ trình này hoặc là một lệnh shell cho ra con số, hoặc là một hành vi quan sát được mô tả cụ thể. Nếu thêm tiêu chí mới, phải thoả một trong hai.

---

## Tóm tắt thứ tự ưu tiên

```
Phase 0: skeleton chạy được          → verify: quickshell -c natsu-shell sạch log, hyprctl đo exclusiveZone = 36
Phase 1: Bar + Clock + Workspaces    → verify: CPU idle <1% (top -b), QSG_RENDER_TIMING ≤16.6ms, QT_SCALE_FACTOR=1.5 ok  [MẶT TIỀN]
Phase 2: Volume + Mic + Battery + launcher → verify: 0 Timer trong module, 20 đổi volume liên tục không frame spike
Phase 3: Tray + DotUpdate + MPRIS    → verify: hover dùng durMicro, reload không leak RSS
Phase 4: OSD + Calendar + Power menu → verify: 2 popup đồng thời p95 ≤16.6ms, RAM +<10MB sau mở-đóng
Phase 5: IPC (ipc call, không dùng msg) + thay waybar → verify: logout/login tự chạy, pgrep waybar rỗng
Phase 6: mobo_drawer (drawer-gated) / mixer / launcher — mỗi cái 1 quyết định riêng;
         KHÔNG làm: network, pill notification, toast (dunst đang giữ tên D-Bus), OSD brightness (không có thiết bị)
```

Mỗi phase kết thúc = một thứ chạy được bằng mắt + một lệnh cho ra con số. Đó là toàn bộ lộ trình.

---

## Phụ lục — v1 → v2 đã vá gì (để review nhanh)

1. **mobo_drawer**: thêm quyết định tường minh (Phase 6.1, drawer-gated) + sửa lỗi nguồn nhiệt (hwmon1 = nvme, coretemp = hwmon5).
2. **Nhóm notify**: verify swaync chưa cài (pill vốn đang ẩn), dunst là daemon thật; bổ sung gate chống double-notification và quyết định giữ dunst, không làm toast; giữ `dot_update` thành pill tĩnh ở P3.
3. **Mic**: thêm `Mic.qml` + `Pipewire.defaultSource` vào Phase 2 (waybar có `pulseaudio#microphone`).
4. **Network**: chuyển từ "chỉ khi có API" (mập mờ) sang **KHÔNG làm**, ghi rõ module có tồn tại nhưng waybar không dùng.
5. **Layout**: thêm bảng 1.5 so sánh trực tiếp waybar ↔ Natsu-Shell; tray giữ ở TRÁI; Power pill là thay đổi duy nhất có chủ ý; yêu cầu ghi vào README.
6. **Tiêu chí không đo được**: bỏ "hyprctl đo drop frame", bỏ `QT_QUICK_BENCHMARK_FPS` (không tồn tại) → thay bằng `QSG_RENDER_TIMING=1` + ngưỡng 16.6ms; "<100ms"/"≤150ms" → proxy đo được (0 Timer, frame spike, dùng đúng token durMicro); `pidstat` → `top -b`/`ps` (sysstat chưa cài).
7. **Phase 0**: ghi chính xác `quickshell -c natsu-shell` / `-p ~/Natsu-Shell` + cách verify exclusiveZone bằng `hyprctl activewindow`/`monitors`.
8. **Cây thư mục**: gắn nhãn phase từng file; **Power.qml dời sang Phase 4** (không còn nút chết ở P1); Phase 1 không còn Tray/Power.
9. **IPC**: `quickshell msg` (deprecated) → `quickshell ipc call -c natsu-shell osd toggle`.
10. **HiDPI**: thêm quy tắc "mọi số nằm trong Theme.qml, logical px" + tiêu chí test `QT_SCALE_FACTOR=1.5`.
11. **OSD brightness**: loại bỏ, kèm phát hiện máy không có `/sys/class/backlight` và keybind brightness đang gọi `brightnessctl` chưa cài.
12. **Giữ nguyên** (đã verify đúng ở v1): palette Half Moon, curve `.55,-0.68,.48,1.682`, motion token khớp looknfeel.lua, danh sách API 0.3.2 đã kiểm, bẫy `property var modelData`, Wlogout.sh tồn tại, và việc chỉnh "Catppuccin" → "Half Moon".