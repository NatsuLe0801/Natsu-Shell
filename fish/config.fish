# config.fish — Natsu-Shell (nguồn trong repo, symlink vào ~/.config/fish/)
# Tắt lời chào mặc định của fish ("Welcome to fish...").
set -g fish_greeting ""
# ~/.local/bin (nơi cài claude) không có trong PATH phiên Hyprland -> foot -> fish
# (bash được vì ~/.bashrc thêm, nhưng fish không đọc .bashrc). fish_add_path
# idempotent: không thêm trùng nếu đã có.
fish_add_path $HOME/.local/bin
# Style Caelestia: fastfetch hiện mỗi lần mở shell interactive.
# Guard: chỉ interactive (không污染 script/ssh non-interactive) và bỏ qua nếu chưa cài.
if status is-interactive
    and command -sq fastfetch
    fastfetch --key-padding-left 5
end