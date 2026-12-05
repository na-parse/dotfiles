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
# ls: color + trailing type indicators
export LS_OPTIONS='-F --color=auto'
command -v dircolors >/dev/null && eval "$(dircolors)"
alias ls='ls $LS_OPTIONS'

# =============================================================================
# Prompt
# =============================================================================
. "$DOTFILES/bash_prompt.sh"

# =============================================================================
# Scoped aliases / functions (common, os, groups, host, user, local)
# =============================================================================
for _s in $DOTFILES_SCOPES; do
    [[ -f "$DOTFILES/$_s/alias.sh" ]] && . "$DOTFILES/$_s/alias.sh"
done
unset _s
