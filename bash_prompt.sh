# bash_prompt.sh
# Shared prompt for Windows (Git Bash), Linux and macOS. Requires bash >= 4.4.
#
#   [ user:host  ] |X=1| [~/cwd]
#   [ MMDD HHMMSS ] (branch*) #
#
#   - ASCII only: multibyte glyphs on the last prompt line make readline
#     redraw the whole line on each keypress, which flashes the cursor in
#     Windows Terminal + Git Bash
#   - |X=n| shows a non-zero exit code of the previous command
#   - git: "*" = unstaged changes (takes priority), "+" = staged only
#   - dynamic segments are built by _prompt_update (PROMPT_COMMAND) into plain
#     variables: no subshell per segment (forks are slow on Windows) and a
#     single `git status` call

# Colors (256-color codes to avoid terminal palette overrides). Raw \001/\002
# markers (readline's \[ \]) so they also work inside expanded variables.
_c() { printf -v "$1" '\001\e[%sm\002' "$2"; }
_c RESET 0
_c dD '38;5;240'  # Decoration elements
_c dU '38;5;51'   # User
_c dR '38;5;227'  # Root user
_c dH '38;5;37'   # Host
_c dW '38;5;51'   # Working directory
_c dG 0           # Git status
_c dT '38;5;240'  # Time
_c dX '38;5;203'  # Exit code, including its | surrounds
unset -f _c

# Build the dynamic segments; must run first in PROMPT_COMMAND to see $?
_prompt_update() {
    local rc=$?
    _ps_rc="" _ps_git=""
    (( rc )) && _ps_rc=" ${dX}|X=${rc}|"

    local status
    if status=$(git status --porcelain=v1 --branch --untracked-files=no \
            2>/dev/null); then
        # Branch line: "## main...origin/main [ahead 1]" / "## No commits yet on main"
        local branch="${status%%$'\n'*}" dirty="" line
        branch="${branch#\#\# }"
        branch="${branch#No commits yet on }"
        branch="${branch%%...*}"
        while IFS= read -r line; do
            [[ $line == '##'* ]] && continue
            if [[ ${line:1:1} != ' ' ]]; then
                dirty="*"
                break
            fi
            dirty="+"
        done <<< "$status"
        _ps_git=" ${dG}(${branch}${dirty})"
    fi
    return "$rc"
}
[[ $PROMPT_COMMAND == *_prompt_update* ]] ||
    PROMPT_COMMAND="_prompt_update${PROMPT_COMMAND:+;$PROMPT_COMMAND}"

# Pad the user:host and timestamp boxes to a common width (fixed per shell)
_ps_id='\u:\h'
_ps_id=${_ps_id@P}
_ps_w=$(( ${#_ps_id} > 11 ? ${#_ps_id} : 11 ))  # 11 = len("MMDD HHMMSS")
printf -v _ps_pad1 '%*s' "$(( _ps_w - ${#_ps_id} ))" ''
printf -v _ps_pad2 '%*s' "$(( _ps_w - 11 ))" ''
_ps_user=$dU
(( EUID == 0 )) && _ps_user=$dR

PS1="\n${dD}[ ${_ps_user}\u${dD}:${dH}\h${_ps_pad1}${dD} ]\${_ps_rc}\
${dD} [${dW}\w${dD}]
${dD}[ ${dT}\D{%m%d %H%M%S}${_ps_pad2}${dD} ]\${_ps_git}${dD} #${RESET} "
unset _ps_id _ps_w _ps_pad1 _ps_pad2 _ps_user
