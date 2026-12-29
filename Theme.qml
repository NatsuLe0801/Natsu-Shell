// Design token duy nhất của Natsu Shell.
// Nguồn giá trị: waybar style.css (Half Moon) + hypr colors.lua/looknfeel.lua. Xem ROADMAP.md Section 2.
pragma Singleton
import QtQuick

QtObject {
    // ---- Palette (ROADMAP 2.1) ----
    readonly property color bg:     "#0F1419"   // nền mọi pill/surface
    readonly property color fg:     "#E6E1CF"   // chữ mặc định (kem)
    readonly property color gray:   "#3A3F4A"   // inactive / border
    readonly property color amber:  "#E6B673"   // clock, temperature
    readonly property color lime:   "#B8CC52"   // disk, nightlight
    readonly property color purple: "#D2A6FF"   // power menu, tooltip border
    readonly property color red:    "#F07178"   // battery, backlight

    // ---- Typography (ROADMAP 2.2) ----
    readonly property string fontFamily:  "JetBrainsMono Nerd Font"
    readonly property int    fontBarSize: 12

    // ---- Surface alpha ----
    readonly property real glassAlpha:   0.78   // nền glass launcher (khớp foot.ini)
    readonly property real surfaceAlpha: 0.88   // nền popup/menu surface (ROADMAP 2.3)

    // ---- Geometry bar ----
    readonly property int barZoneH:    36   // chiều cao vùng reserved (exclusiveZone)
    readonly property int barSurfaceH: 58   // chiều cao surface bar = 36 + gaps_in(20) + border(2) hiện tại;
                                            // pill căn giữa trong khoảng trống này. Đổi gaps_in thì phải đổi số này.

    // ---- Spacing & radius (ROADMAP 2.3) — mọi giá trị là logical px ----
    readonly property int pillH:       26
    readonly property int padX:        15
    readonly property int spacingPill: 3
    readonly property int marginX:     8
    readonly property int radiusPill:  50

    // ---- Motion (ROADMAP 2.4) — đồng bộ looknfeel.lua của Hyprland ----
    readonly property list<real> springPop: [0.55, -0.68, 0.48, 1.682]   // workspace pill width (spring overshoot)
    readonly property int durMicro:    130   // hover, đổi màu
    readonly property int durStandard: 250   // tooltip, pill expand, OSD
    readonly property int durSurface:  300   // launcher, calendar slide
}