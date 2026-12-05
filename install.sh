#!/usr/bin/env bash
# install.sh: point ~/.bashrc, ~/.profile and ~/.inputrc at this repo, and
# merge .ssh/authorized_keys into ~/.ssh/authorized_keys (append-only).
# Writes thin stubs (not symlinks - Git Bash symlinks silently degrade to
# copies without Developer Mode). Existing files that differ from the stub
# are backed up to <file>.pre-dotfiles.<timestamp>. Safe to re-run.
set -euo pipefail

DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STAMP="$(date +%Y%m%d-%H%M%S)"

# =============================================================================
# Helpers
# =============================================================================
# Write stub content to target, backing up anything different already there
_install_stub() {
    local target="$1" content="$2"
    if [[ -f "$target" ]] && [[ "$(cat "$target")" == "$content" ]]; then
        echo "ok        $target"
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
    echo "merged    $target (+$added key(s))"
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

# Git Bash prefers ~/.bash_profile over ~/.profile; warn if one shadows ours
if [[ -f "$HOME/.bash_profile" ]]; then
    echo "note: ~/.bash_profile exists and takes precedence over ~/.profile;"
    echo "      make sure it sources ~/.profile or ~/.bashrc"
fi
