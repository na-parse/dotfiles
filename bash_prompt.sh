# bash_prompt.sh
# Shared prompt for Windows (Git Bash) and Linux. Requires bash >= 4.2.
# Supersedes the older per-host dns:~/dotfiles/bash_prompt.sh variant.
#   - git_prompt uses a single `git status` call (process spawns are slow
#     on Windows, especially on network drives)
#   - timestamp uses the \D{} prompt escape instead of spawning `date`
#   - HORCMINST is evaluated at prompt render time, not at definition time

# Git-awareness in-prompt
git_prompt() {
    local status
    status=$(git status --porcelain=v1 --branch --untracked-files=no \
        2>/dev/null) || return

    # Branch line: "## main...origin/main [ahead 1]" / "## No commits yet on main"
    local git_branch="${status%%$'\n'*}"
    git_branch="${git_branch#\#\# }"
    git_branch="${git_branch#No commits yet on }"
    git_branch="${git_branch%%...*}"

    # "*" = unstaged changes (takes priority), "+" = staged only
    local git_dirty="" line
    while IFS= read -r line; do
        [[ $line == '##'* ]] && continue
        if [[ ${line:1:1} != ' ' ]]; then
            git_dirty="*"
            break
        fi
        git_dirty="+"
    done <<< "$status"

    echo "( ${git_branch}${git_dirty} )"
}

# Predefine colors (256-color codes to avoid terminal palette overrides)
RESET="\[\e[0m\]"
DARK_GRAY="\[\e[38;5;240m\]"
CYAN="\[\e[38;5;37m\]"
LIGHT_CYAN="\[\e[38;5;51m\]"
LIGHT_YELLOW="\[\e[38;5;227m\]"

# Define specific colors
dD=$DARK_GRAY    # Decoration elements
dU=$LIGHT_CYAN   # d.User
dR=$LIGHT_YELLOW # d.RootUser
dH=$CYAN         # d.Host
dW=$LIGHT_CYAN   # d.Working Directory
dG=$RESET        # d.GitStatus
dT=$DARK_GRAY    # d.Time

# Regular user vs. root distinction
prompt_user() {
    if [[ $(id -u) -eq 0 ]]; then
        echo "${dR}\u${RESET}"
    else
        echo "${dU}\u${RESET}"
    fi
}

PS1="\n${dD}┌─[$(prompt_user)${dD}:${dH}\h${dD}]─[${dW}\w${dD}]\n\
${dD}└─[${dT}\D{%m%d %H%M%S}${dD}]─${dG}\$(git_prompt)${dD}\
\$([[ -v HORCMINST ]] && echo \"${dD}─[${dG}HORCMINST=\$HORCMINST${dD}]\")\
─# ${RESET}"
