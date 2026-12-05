# ~/dotfiles/bashrc: sourced by the ~/.bashrc stub written by install.sh
# Shared across Windows (Git Bash) and Linux hosts. Per-OS, group, host and
# user behaviour lives in scope directories - see env.sh.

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

# Completion for non-login shells too (su, tmux panes); login shells already
# load it from /etc/profile.d
if [[ -z ${BASH_COMPLETION_VERSINFO-} ]] && ! shopt -oq posix &&
        [[ -r /usr/share/bash-completion/bash_completion ]]; then
    . /usr/share/bash-completion/bash_completion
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
