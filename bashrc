# ~/dotfiles/bashrc: sourced by the ~/.bashrc stub written by install.sh
# Shared across Windows (Git Bash) and Linux hosts. OS- and host-specific
# behaviour lives in <layer>-<os>.sh / <layer>-<host>.sh override files.

# Interactive shells only
[[ $- == *i* ]] || return

DOTFILES="${DOTFILES:-$HOME/dotfiles}"

# =============================================================================
# Platform detection
# =============================================================================
# DOTFILES_OS: "windows" (Git Bash / MSYS / Cygwin) or "linux"
case "$OSTYPE" in
    msys*|cygwin*) DOTFILES_OS=windows ;;
    *)             DOTFILES_OS=linux ;;
esac

# =============================================================================
# Environment
# =============================================================================
# ls: color + trailing type indicators
export LS_OPTIONS='-F --color=auto'
command -v dircolors >/dev/null && eval "$(dircolors)"
alias ls='ls $LS_OPTIONS'

export EDITOR="vim"
export PATH="$HOME/.local/bin:$PATH"

# =============================================================================
# Prompt
# =============================================================================
. "$DOTFILES/bash_prompt.sh"

# =============================================================================
# Addresses & Aliases
# =============================================================================
# Addresses first so aliases can reference them. Each layer loads global,
# then OS (<name>-<os>.sh), then host (<name>-<short hostname, lowercase>.sh);
# later files override earlier ones. Secrets are not loaded here - see
# secret() in alias.sh
_host="${HOSTNAME%%.*}"
for _layer in addresses alias; do
    for _f in "$DOTFILES/$_layer"{,-"$DOTFILES_OS",-"${_host,,}"}.sh; do
        [[ -f "$_f" ]] && . "$_f"
    done
done
unset _f _layer _host
