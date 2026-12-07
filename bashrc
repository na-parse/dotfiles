# ~/dotfiles/bashrc: sourced by the ~/.bashrc stub written by install.sh
# Shared across Windows (Git Bash), Linux and macOS hosts. Per-OS, group, host
# and user behaviour lives in scope directories - see env.sh.

DOTFILES="${DOTFILES:-$HOME/dotfiles}"

# Environment for every shell, including `ssh host cmd` (Debian bash reads
# ~/.bashrc for those) - must come before the interactive guard
. "$DOTFILES/env.sh"

# Interactive shells only
[[ $- == *i* ]] || return

# =============================================================================
# Interactive environment
# =============================================================================
# History: skip duplicates and space-prefixed lines, append (don't overwrite)
# on exit so concurrent sessions keep their history, timestamps
HISTCONTROL=ignoreboth
HISTSIZE=10000
HISTFILESIZE=20000
HISTTIMEFORMAT='%F %T '
shopt -s histappend

# Completion: system (Debian; login shells may already have it from
# /etc/profile.d) or Homebrew bash-completion@2 (macOS)
if [[ -z ${BASH_COMPLETION_VERSINFO-} ]] && ! shopt -oq posix; then
    for _bc in /usr/share/bash-completion/bash_completion \
            "${HOMEBREW_PREFIX:-/opt/homebrew}/etc/profile.d/bash_completion.sh"; do
        [[ -r $_bc ]] && { . "$_bc"; break; }
    done
    unset _bc
fi

# ls: color + trailing type indicators
export LS_OPTIONS='-F --color=auto'
command -v dircolors >/dev/null && eval "$(dircolors)"
alias ls='ls $LS_OPTIONS'

# =============================================================================
# Prompt
# =============================================================================
. "$DOTFILES/bash_prompt.sh"

# Terminal/tab title: user@host: cwd
case "$TERM" in
    xterm*|rxvt*|screen*|tmux*) PS1="\[\e]0;\u@\h: \w\a\]$PS1" ;;
esac

# =============================================================================
# Scoped aliases / functions (common, os, groups, host, user, local)
# =============================================================================
for _s in $DOTFILES_SCOPES; do
    [[ -f "$DOTFILES/$_s/alias.sh" ]] && . "$DOTFILES/$_s/alias.sh"
done
unset _s

# =============================================================================
# Update check: notify only, never pulls (servers are pulled by vmupgrade)
# =============================================================================
# At most once a day, fetch origin in the background (detached, no prompts,
# time-limited). At every login, report how the clone compares to its
# upstream as of the last fetch - no network. Silent when there is nothing to
# report or no clone/remote. Disable with DOTFILES_UPDATE_CHECK=0.
_df_update_check() {
    local stamp="$DOTFILES/.git/update-check" now last=0 line ab='' mod='' t=''
    local ahead behind msg='' hint
    [[ ${DOTFILES_UPDATE_CHECK:-1} != 0 && -d $DOTFILES/.git ]] || return 0
    command -v git >/dev/null || return 0

    printf -v now '%(%s)T' -1
    [[ -r $stamp ]] && read -r last < "$stamp"
    [[ $last =~ ^[0-9]+$ ]] || last=0
    if (( now - last >= 86400 )) && { echo "$now" > "$stamp"; } 2>/dev/null; then
        command -v timeout >/dev/null && t='timeout 20'
        ( GIT_TERMINAL_PROMPT=0 \
          GIT_SSH_COMMAND='ssh -o BatchMode=yes -o ConnectTimeout=5' \
          $t git -C "$DOTFILES" fetch -q origin </dev/null >/dev/null 2>&1 & )
    fi

    # One git call: "# branch.ab +<ahead> -<behind>" plus a line per change
    while IFS= read -r line; do
        case $line in
            '# branch.ab '*) ab=${line#'# branch.ab '} ;;
            '#'*) ;;
            *) mod=1 ;;
        esac
    done < <(git -C "$DOTFILES" status --porcelain=v2 --branch -uno 2>/dev/null)

    ahead=${ab%% *}; ahead=${ahead#+}; behind=${ab##*-}
    (( ${behind:-0} )) && msg+=", $behind behind"
    (( ${ahead:-0} )) && msg+=", $ahead ahead"
    [[ $mod ]] && msg+=", local edits"
    [[ $msg ]] || return 0
    if (( ${ahead:-0} )) || [[ $mod ]]; then
        hint=$DOTFILES; [[ $hint == "$HOME"/* ]] && hint="~${hint#"$HOME"}"
        hint="check: git -C $hint status (ff-only pull may fail)"
    else
        hint="update: dotup"
    fi
    echo "dotfiles: ${msg#, } - $hint"
}
_df_update_check
unset -f _df_update_check
