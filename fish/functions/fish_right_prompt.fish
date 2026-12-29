# fish_right_prompt — nửa phải prompt, kiểu Caelestia:
#   ⌂ dir  △ branch  ▴ahead ▿behind  +thêm(xanh lá) ±sửa(đỏ)
#   Màu file theo GitHub: +N xanh lá #3FB950 (file mới/staged),
#   ±N đỏ #F85149 (sửa/xoá/conflict). Ngoài repo git thì chỉ hiện dir.
function fish_right_prompt
    set -l blue (set_color blue)
    set -l brblue (set_color brblue)
    set -l green (set_color green)
    set -l red (set_color red)
    set -l normal (set_color normal)
    set -l bold (printf '\e[1m')
    set -l boff (printf '\e[22m')
    set -l it (printf '\e[3m')
    set -l itoff (printf '\e[23m')
    set -l gh_green (printf '\e[1;38;2;63;185;80m')
    set -l gh_red (printf '\e[1;38;2;248;81;73m')

    # --- thư mục làm việc ---
    set -l dir ""
    if test "$PWD" = "$HOME"
        set dir "⌂"                      # đang ở home
    else if string match -q "$HOME/*" "$PWD"
        set -l rel (string replace "$HOME/" "" "$PWD")
        set -l comps (string split / "$rel")
        if test (count $comps) -gt 2
            set dir "□ "(string join / $comps[-2..-1])   # cắt còn 2 cấp cuối
        else
            set dir "⌂ "(string join / $comps)
        end
    else
        # ngoài home: hiện 2 cấp cuối của đường dẫn tuyệt đối
        set -l comps (string split / "$PWD")
        if test (count $comps) -gt 2
            set dir "□ "(string join / $comps[-2..-1])
        else
            set dir (string join / "$PWD")
        end
    end
    set -l out "$blue$it$dir$itoff$normal"

    # --- git (nếu trong repo) ---
    if command -sq git; and command git rev-parse --git-dir &>/dev/null
        set -l st (command git status --porcelain -b 2>/dev/null)
        if test -n "$st"
            set -l hdr $st[1]                          # "## main...origin/main [ahead 1]"
            set -l h (string replace -r '^## ' '' "$hdr")

            # tên branch (kể cả repo chưa có commit / detached HEAD)
            set -l brname ""
            if string match -q 'No commits yet on *' "$h"
                set brname (string replace 'No commits yet on ' '' "$h")
            else if string match -q 'HEAD *' "$h"
                set brname (command git rev-parse --short HEAD 2>/dev/null)
            else
                set brname (string split -m1 ' ' (string split -m1 '...' "$h")[1])[1]
            end

            # lưu ý: string match -r của fish in kết quả ra stdout, KHÔNG set $match,
            # nên tách số bằng string replace -r ('$1' trong replacement).
            set -l ahead ""
            if string match -q '*ahead*' "$h"
                set ahead (string replace -r '^.*ahead ([0-9]+).*$' '$1' "$h")
            end
            set -l behind ""
            if string match -q '*behind*' "$h"
                set behind (string replace -r '^.*behind ([0-9]+).*$' '$1' "$h")
            end

            # đếm file: mới (?? / A) -> xanh lá; còn lại (M/D/R/U) -> đỏ
            set -l add 0
            set -l mod 0
            for l in $st[2..-1]
                # porcelain XY: X=staged, Y=worktree. So sánh ký tự theo nghĩa đen.
                set -l x (string sub -l 1 -- "$l")
                set -l y (string sub -s 2 -l 1 -- "$l")
                if test "$x$y" = "??"; or test "$x" = "A"; or test "$x$y" = " A"
                    set add (math $add + 1)      # file mới: untracked / staged / intent-to-add
                else
                    set mod (math $mod + 1)      # sửa / xoá / rename / conflict
                end
            end

            set -l git_part "$brblue$bold$it△$itoff$boff $brblue$it$brname$itoff$normal"
            if test -n "$ahead"
                set git_part "$git_part $green$it▴$ahead$itoff$normal"
            end
            if test -n "$behind"
                set git_part "$git_part $red$it▿$behind$itoff$normal"
            end
            if test $add -gt 0
                set git_part "$git_part $gh_green+$add$boff$normal"
            end
            if test $mod -gt 0
                set git_part "$git_part $gh_red±$mod$boff$normal"
            end
            set out "$out $git_part"
        end
    end
    printf '%s' "$out"
end