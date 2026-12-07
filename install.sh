#!/usr/bin/env bash
# install.sh: point ~/.bashrc, ~/.profile and ~/.inputrc at this repo, and
# merge .ssh/authorized_keys into ~/.ssh/authorized_keys (append-only).
# Writes thin stubs (not symlinks - Git Bash symlinks silently degrade to
# copies without Developer Mode). Existing files that differ from the stub
# are backed up to <file>.pre-dotfiles.<timestamp>. Safe to re-run.
# Enables hooks/ so it re-runs itself after every pull.
#   -q, --quiet   print only changes and warnings (used by hooks/post-merge)
set -euo pipefail

QUIET=
[[ ${1-} == -q || ${1-} == --quiet ]] && QUIET=1

DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STAMP="$(date +%Y%m%d-%H%M%S)"

# =============================================================================
# Helpers
# =============================================================================
# Status line for something already in place; silent with --quiet
_ok() { [[ $QUIET ]] || echo "ok        $1"; }

# Write stub content to target, backing up anything different already there
_install_stub() {
    local target="$1" content="$2"
    if [[ -f "$target" ]] && [[ "$(cat "$target")" == "$content" ]]; then
        _ok "$target"
        return
    fi
    # Replace our own older stubs in place; back up anything else
    if [[ -e "$target" || -L "$target" ]] &&
            [[ "$(head -n1 "$target" 2>/dev/null)" != "# Managed by "* ]]; then
        mv "$target" "$target.pre-dotfiles.$STAMP"
        echo "backup    $target -> $target.pre-dotfiles.$STAMP"
    fi
    printf '%s\n' "$content" > "$target"
    echo "installed $target"
}

# Append keys from src missing in target; never removes existing keys
_merge_keys() {
    local src="$1" target="$2" key added=0
    mkdir -p "$(dirname "$target")"
    chmod 700 "$(dirname "$target")"
    touch "$target"
    while IFS= read -r key || [[ -n "$key" ]]; do
        [[ -z "$key" || "$key" == '#'* ]] && continue
        grep -qxF -- "$key" "$target" && continue
        # Guard against a target missing its trailing newline
        [[ -s "$target" && -n "$(tail -c1 "$target")" ]] && echo >> "$target"
        printf '%s\n' "$key" >> "$target"
        added=$((added + 1))
    done < "$src"
    chmod 600 "$target"
    if (( added )); then
        echo "merged    $target (+$added key(s))"
    else
        _ok "$target"
    fi
}

# =============================================================================
# Stubs
# =============================================================================
_install_stub "$HOME/.bashrc" "# Managed by $DOTFILES/install.sh
export DOTFILES=\"$DOTFILES\"
[ -f \"\$DOTFILES/bashrc\" ] && . \"\$DOTFILES/bashrc\""

_install_stub "$HOME/.profile" "# Managed by $DOTFILES/install.sh
export DOTFILES=\"$DOTFILES\"
[ -f \"\$DOTFILES/profile\" ] && . \"\$DOTFILES/profile\""

_install_stub "$HOME/.inputrc" "# Managed by $DOTFILES/install.sh
\$include $DOTFILES/inputrc"

# =============================================================================
# SSH
# =============================================================================
_merge_keys "$DOTFILES/.ssh/authorized_keys" "$HOME/.ssh/authorized_keys"

# =============================================================================
# Git identity for commits made in this clone, only where none is configured
# (ops VM accounts) - see update-from-host.sh
# =============================================================================
if ! git -C "$DOTFILES" config user.email >/dev/null; then
    git -C "$DOTFILES" config user.name "na-parse"
    git -C "$DOTFILES" config user.email \
        "18557703+na-parse@users.noreply.github.com"
    echo "git       repo-local identity set in $DOTFILES"
fi

# =============================================================================
# Hooks: re-run this installer after every pull/merge (hooks/post-merge), so
# new install targets and authorized_keys apply without anyone remembering
# =============================================================================
hooks_path="$(git -C "$DOTFILES" config --local core.hooksPath || true)"
case "$hooks_path" in
    hooks) _ok "core.hooksPath=hooks" ;;
    "")    git -C "$DOTFILES" config --local core.hooksPath hooks
           echo "hooks     core.hooksPath=hooks (install.sh re-runs after pull)" ;;
    *)     echo "note: core.hooksPath is '$hooks_path', not changed; install.sh"
           echo "      will not re-run after pull" ;;
esac

# =============================================================================
# macOS: Apple's git keeps its bash completion inside the developer tools,
# where bash-completion does not look; link it into the user completion dir
# (lazy-loaded). Homebrew git ships its own. An existing file is left alone
# =============================================================================
if [[ $(uname -s) == Darwin && ! -x /opt/homebrew/bin/git ]] &&
        src="$(xcode-select -p 2>/dev/null)/usr/share/git-core/git-completion.bash" &&
        [[ -r $src ]]; then
    dst="${XDG_DATA_HOME:-$HOME/.local/share}/bash-completion/completions/git"
    if [[ -e $dst || -L $dst ]]; then
        _ok "$dst"
    else
        mkdir -p "${dst%/*}" && ln -s "$src" "$dst"
        echo "linked    $dst -> $src"
    fi
fi

# =============================================================================
# Warnings
# =============================================================================
# The prompt needs bash >= 4.4 (macOS ships 3.2 and defaults to zsh)
if [[ -z $QUIET ]] && ! "${SHELL:-/bin/sh}" -c \
        '(( BASH_VERSINFO[0] * 100 + BASH_VERSINFO[1] >= 404 ))' 2>/dev/null; then
    echo "note: login shell ${SHELL:-unset} is not bash >= 4.4; see README"
fi

# Git Bash prefers ~/.bash_profile over ~/.profile; warn if one shadows ours
if [[ -z $QUIET && -f "$HOME/.bash_profile" ]]; then
    echo "note: ~/.bash_profile exists and takes precedence over ~/.profile;"
    echo "      make sure it sources ~/.profile or ~/.bashrc"
fi
