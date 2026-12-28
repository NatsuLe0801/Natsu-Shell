// Design token duy nhất của Natsu Shell.
// Nguồn giá trị: waybar style.css (Half Moon) + hypr colors.lua/looknfeel.lua. Xem ROADMAP.md Section 2.
pragma Singleton
import QtQuick

QtObject {
    // ---- Palette (ROADMAP 2.1) ----
    readonly property color bg:       "#0F1419"   // nền mọi pill/surface
    readonly property color fg:       "#E6E1CF"   // chữ mặc định (kem)
    readonly property color fgAlt:    "#F3F4F5"   // chữ trắng ấm
    readonly property color gray:     "#3A3F4A"   // inactive / border
    readonly property color amber:    "#E6B673"   // clock, temperature
    readonly property color lime:     "#B8CC52"   // disk, nightlight
    readonly property color blue:     "#59C2FF"   // volume, network-alt
    readonly property color purple:   "#D2A6FF"   // power menu, tooltip border
    readonly property color teal:     "#95E6CB"   // notification, gradient đầu
    readonly property color red:      "#F07178"   // battery, backlight
    readonly property color orange:   "#FF8F40"   // network
    readonly property color critical: "#F53C3C"   // battery critical
    // Signature gradient 45°, khớp active_border của Hyprland
    readonly property list<color> gradient: [teal, blue, purple]

    // ---- Typography (ROADMAP 2.2) ----
    readonly property string fontFamily:     "JetBrainsMono Nerd Font"
    readonly property int    fontBarSize:    12
    readonly property int    fontLabelSize:  10
    readonly property int    fontPopupTitle: 16
    readonly property int    fontBody:       13

    // ---- Geometry bar ----
    readonly property int barZoneH:    36   // chiều cao vùng reserved (exclusiveZone)
    readonly property int barSurfaceH: 58   // chiều cao surface bar = 36 + gaps_in(20) + border(2) hiện tại;
                                            // pill căn giữa trong khoảng trống này. Đổi gaps_in thì phải đổi số này.

    // ---- Spacing & radius (ROADMAP 2.3) — mọi giá trị là logical px ----
    readonly property int pillH:       26
    readonly property int padX:        15
    readonly property int spacingPill: 3
    readonly property int marginX:     8
    readonly property int marginTop:   3
    readonly property int radiusPill:  50
    readonly property int radiusItem:  15
    readonly property int radiusPopup: 10
    readonly property int osdInset:    5
    readonly property int sliderW:     80
    readonly property int sliderH:     5

    // ---- Motion (ROADMAP 2.4) — đồng bộ looknfeel.lua của Hyprland ----
    readonly property string springPop: "cubic-bezier(.55,-0.68,.48,1.682)"
    readonly property string easeOut:   "cubic-bezier(.23,1,.32,1)"
    readonly property string fade:      "cubic-bezier(.5,.5,.75,1)"
    readonly property int durMicro:    130   // hover, đổi màu
    readonly property int durStandard: 250   // tooltip, pill expand, OSD
    readonly property int durSurface:  300   // launcher, calendar slide
    readonly property real animationScale: 1.0
}