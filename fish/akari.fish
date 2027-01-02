# The Akari look for fish: a pill prompt in the shell's colours. Linked to ~/.config/fish/akari.fish
# and loaded from config.fish. Put your own lines after it there and they win.
# AppFiles.qml keeps the akari_* colours up to date, also in terminals that are already open.
status is-interactive; or return

function fish_greeting
    type -q fastfetch; or return
    # A text console has no icons, so it gets fastfetch's usual lines.
    test "$TERM" = linux; and fastfetch --config none; or fastfetch
end

if type -q eza; and test "$TERM" != linux
    alias ls 'eza --icons=auto --group-directories-first'
end
if test "$TERM" = xterm-kitty; and type -q kitten
    alias ssh 'kitten ssh'
end

# A text console has no rounded glyphs, so it keeps fish's own prompt.
test "$TERM" = linux; and return

# After you press Enter, the prompt shrinks to just the arrow.
set -g fish_transient_prompt 1
set -g fish_prompt_pwd_dir_length 0

# __akari_pill <background> <text colour> <text>
function __akari_pill
    set_color normal; set_color $argv[1]; printf '\ue0b6'
    set_color --background $argv[1] $argv[2]; printf '%s' $argv[3]
    set_color normal; set_color $argv[1]; printf '\ue0b4'
    set_color normal
end

function __akari_time -a ms
    if test $ms -lt 1000
        echo {$ms}ms
    else if test $ms -lt 60000
        echo (math -s1 $ms / 1000)s
    else
        echo (math -s0 $ms / 60000)m (math -s0 "$ms % 60000 / 1000")s
    end
end

# The last two folders, with an icon for where you are.
function __akari_dir
    set -l path (string replace -r "^"(string escape --style=regex -- $HOME)'(?=/|$)' '~' -- $PWD)
    set -l parts (string split -n / -- $path)
    set -l icon \uf07b
    test "$path" = '~'; and set icon \uf015
    test (count $parts) -gt 2; and set path …/(string join / -- $parts[-2..-1])
    echo "$icon $path"
end

function __akari_git
    set -l info (GIT_OPTIONAL_LOCKS=0 command git status --porcelain --branch --ignore-submodules 2>/dev/null); or return
    set -l branch (string replace -r '^## (No commits yet on )?' '' -- $info[1] | string replace -r '(\.\.\.| \[| \().*' '')
    test "$branch" = HEAD; and set branch (command git rev-parse --short HEAD 2>/dev/null)
    set -l ahead (string match -rg 'ahead (\d+)' -- $info[1])
    set -l behind (string match -rg 'behind (\d+)' -- $info[1])
    set -l out \ue725" "(string shorten -m 24 -- $branch)
    test (count $info) -gt 1; and set out "$out •"
    test -n "$ahead"; and set out "$out ↑$ahead"
    test -n "$behind"; and set out "$out ↓$behind"
    echo $out
end

function fish_prompt
    set -l code $status
    set -l accent $akari_accent white; set -l ink $akari_ink black
    set -l ctl $akari_ctl brblack; set -l fg $akari_fg white; set -l bad $akari_bad red
    set -l arrow $accent[1]
    test $code -ne 0; and set arrow $bad[1]
    if not contains -- --final-rendering $argv
        if set -q SSH_TTY
            __akari_pill $ctl[1] $fg[1] $USER@$hostname; printf ' '
        end
        __akari_pill $accent[1] $ink[1] (__akari_dir)
        set -l git (__akari_git)
        test -n "$git"; and printf ' '; and __akari_pill $ctl[1] $fg[1] "$git"
        test "$CMD_DURATION" -gt 0 2>/dev/null; and printf ' '; and __akari_pill $ctl[1] $fg[1] \uf017" "(__akari_time $CMD_DURATION)
        printf '\n'
    end
    set_color --bold $arrow; printf '❯ '
    set_color normal
end

function __akari_repaint --on-variable akari_accent
    commandline -f repaint
end
