# config.fish — Natsu-Shell (nguồn trong repo, symlink vào ~/.config/fish/)
# Style Caelestia: fastfetch hiện mỗi lần mở shell interactive.
# Guard: chỉ interactive (không污染 script/ssh non-interactive) và bỏ qua nếu chưa cài.
if status is-interactive
    and command -sq fastfetch
    fastfetch
end