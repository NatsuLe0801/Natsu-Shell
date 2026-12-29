#!/usr/bin/env bash
# Cài Natsu-Shell trên máy Arch + Hyprland: packages, link shell + dotfiles (hypr/foot), bộ gõ Ngó Sen, rEFInd.
# Chạy từ thư mục repo: ./install.sh
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# --- Packages cần có cho shell ---
PACKAGES=(quickshell ttf-jetbrains-mono-nerd ttf-firacode-nerd fish fastfetch)
missing=()
for pkg in "${PACKAGES[@]}"; do
    pacman -Qq "$pkg" &>/dev/null || missing+=("$pkg")
done

if [ ${#missing[@]} -gt 0 ]; then
    echo ">> Cài packages: ${missing[*]}"
    sudo pacman -S --needed "${missing[@]}"
else
    echo ">> Packages đã đủ."
fi

# --- Link shell vào ~/.config/quickshell/natsu-shell ---
# quickshell chạy bằng: quickshell -c natsu-shell (tìm trong ~/.config/quickshell/)
LINK="$HOME/.config/quickshell/natsu-shell"
if [ -e "$LINK" ] || [ -L "$LINK" ]; then
    if [ "$(readlink -f "$LINK")" = "$SCRIPT_DIR" ]; then
        echo ">> Link shell đã sẵn: $LINK"
    else
        echo "!! $LINK đã tồn tại và không trỏ về repo này — tự xử lý rồi chạy lại." >&2
        exit 1
    fi
else
    mkdir -p "$HOME/.config/quickshell"
    ln -s "$SCRIPT_DIR" "$LINK"
    echo ">> Đã link shell: $LINK -> $SCRIPT_DIR"
fi

# --- Dotfiles: dọn link hỏng trỏ vào ~/dotfiles cũ ---
# Chỉ xoá link CHẾT có target chứa "dotfiles" — không đụng file thật hay link khác.
for f in "$HOME"/.config/* "$HOME"/.config/hypr/*; do
    if [ -L "$f" ] && [ ! -e "$f" ]; then
        case "$(readlink "$f")" in
            *dotfiles*) rm "$f"; echo ">> Đã xoá link hỏng: $f" ;;
        esac
    fi
done

# --- Dotfiles: symlink hyprland.lua + foot.ini từ repo (repo = nguồn thật) ---
deploy_link() {  # $1: đường dẫn trong repo, $2: đích trong ~/.config
    local src="$SCRIPT_DIR/$1" dst="$2"
    if [ -L "$dst" ] && [ "$(readlink -f "$dst")" = "$src" ]; then
        echo ">> Đã link: $dst"
    elif [ -e "$dst" ] || [ -L "$dst" ]; then
        echo "!! $dst đã tồn tại (không phải link về repo) — tự xử lý rồi chạy lại." >&2
        exit 1
    else
        mkdir -p "$(dirname "$dst")"
        ln -s "$src" "$dst"
        echo ">> Đã link: $dst -> $src"
    fi
}
deploy_link "hypr/hyprland.lua" "$HOME/.config/hypr/hyprland.lua"
deploy_link "foot/foot.ini"     "$HOME/.config/foot/foot.ini"
deploy_link "fish/config.fish"  "$HOME/.config/fish/config.fish"
deploy_link "fish/functions"    "$HOME/.config/fish/functions"
deploy_link "fastfetch"         "$HOME/.config/fastfetch"

# --- Bộ gõ tiếng Việt Ngó Sen (tùy chọn) ---
if read -r -p "Cài bộ gõ tiếng Việt Ngó Sen (fcitx5 + fcitx5-ngosen)? [y/N] " ans && [[ "$ans" =~ ^[Yy]$ ]]; then
    sudo pacman -S --needed fcitx5 fcitx5-gtk fcitx5-qt fcitx5-ngosen
    echo ">> Xong. Lưu ý: tự thêm fcitx5 vào autostart của Hyprland (VD: fcitx5 -d --replace)."
else
    echo ">> Bỏ qua bộ gõ tiếng Việt."
fi

# --- rEFInd (menu boot UEFI cho máy dual-boot) tùy chọn ---
# Guard UEFI: refind chỉ chạy trên firmware EFI. Không chạm ESP của đĩa OS khác;
# entry NVRAM cũ (Windows/Linux) được giữ nguyên làm fallback.
if [ -d /sys/firmware/efi ]; then
    if read -r -p "Cài rEFInd (menu boot UEFI dual-boot)? [y/N] " ans && [[ "$ans" =~ ^[Yy]$ ]]; then
        sudo pacman -S --needed refind
        sudo refind-install
        echo ">> Kiểm tra: efibootmgr -v — rEFInd nên nằm đầu BootOrder;"
        echo "   entry cũ (Windows Boot Manager / Linux Boot Manager) vẫn còn làm fallback."
    else
        echo ">> Bỏ qua rEFInd."
    fi
else
    echo ">> Không phải máy UEFI — bỏ qua rEFInd."
fi

echo ">> Xong! Chạy shell: quickshell -c natsu-shell"