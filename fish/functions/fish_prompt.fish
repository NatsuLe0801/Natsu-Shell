# fish_prompt — nửa trái prompt, kiểu Caelestia:
#   [◄ Xs] ⭘ user ◎   (◎ = lệnh thành công màu vàng, ○ = lỗi màu tím)
#   ◄ Xs chỉ hiện khi lệnh trước chạy >= 2s.
function fish_prompt
    # Đọc exit status TRƯỚC khi chạy lệnh nào khác ($status bị ghi đè sau mỗi lệnh)
    set -l st $status

    set -l yellow (set_color bryellow)
    set -l purple (set_color brmagenta)
    set -l normal (set_color normal)
    set -l bold (printf '\e[1m')
    set -l boff (printf '\e[22m')
    set -l it (printf '\e[3m')
    set -l itoff (printf '\e[23m')

    set -l white (set_color white)
    set -l out ""
    if set -q CMD_DURATION; and test $CMD_DURATION -ge 2000
        set out "$out$white$it◄ "(math -s0 "$CMD_DURATION / 1000")"s$itoff$normal "
    end
    set out "$out$yellow$bold$it⭘ $USER$itoff$boff$normal "
    if test $st -eq 0
        set out "$out$yellow$bold$it◎$itoff$boff$normal "
    else
        set out "$out$purple$it○$itoff$normal "
    end
    printf '%s' "$out"
end