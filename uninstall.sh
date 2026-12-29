#!/usr/bin/env bash
# Gỡ Natsu-Shell + dotfiles đã link (quickshell/hypr/foot) khỏi ~/.config.
# An toàn: chỉ xoá symlink trỏ đúng về repo này; file trong repo không bị đụng.
# KHÔNG gỡ rEFInd (gỡ boot manager tự động có rủi ro mất boot — nếu cần thì gỡ tay).
# Chạy từ thư mục repo: ./uninstall.sh
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# --- Dừng bar đang chạy ---
if pkill -f "quickshell -c natsu-shell" 2>/dev/null; then
    echo ">> Đã dừng quickshell (natsu-shell)."
fi

# --- Xoá symlink nếu đúng trỏ về repo này ---
remove_link() {  # $1: đường dẫn symlink, $2: target mong đợi (đường dẫn tuyệt đối)
    local link="$1" expect="$2"
    if [ -L "$link" ] && [ "$(readlink -f "$link")" = "$expect" ]; then
        rm "$link"
        echo ">> Đã gỡ: $link"
    elif [ -e "$link" ] || [ -L "$link" ]; then
        echo "!! $link tồn tại nhưng không trỏ về repo — giữ nguyên, tự xử lý nếu muốn." >&2
    else
        echo ">> $link không tồn tại — bỏ qua."
    fi
}
remove_link "$HOME/.config/quickshell/natsu-shell" "$SCRIPT_DIR"
remove_link "$HOME/.config/hypr/hyprland.lua"      "$SCRIPT_DIR/hypr/hyprland.lua"
remove_link "$HOME/.config/foot/foot.ini"          "$SCRIPT_DIR/foot/foot.ini"

# --- Packages (tùy chọn) ---
if read -r -p "Gỡ luôn packages đã cài (quickshell, font nerd, fcitx5...)? [y/N] " ans && [[ "$ans" =~ ^[Yy]$ ]]; then
    to_remove=()
    for pkg in quickshell ttf-jetbrains-mono-nerd fcitx5 fcitx5-gtk fcitx5-qt fcitx5-ngosen; do
        pacman -Qq "$pkg" &>/dev/null && to_remove+=("$pkg")
    done
    if [ ${#to_remove[@]} -gt 0 ]; then
        sudo pacman -Rns "${to_remove[@]}"
    else
        echo ">> Không có package nào của Natsu-Shell còn cài."
    fi
else
    echo ">> Giữ lại packages."
fi

echo ">> Xong. Lưu ý: Hyprland lần kế tiếp sẽ tự tạo config mặc định (hyprland.lua đã gỡ);"
echo "   rEFInd không bị đụng tới — gỡ boot manager phải làm tay nếu thật sự cần."