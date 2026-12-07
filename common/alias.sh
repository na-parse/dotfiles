# common/alias.sh: interactive aliases and functions, every host

# =============================================================================
# Secrets
# =============================================================================
# Print one secret: ${SECRETS_DIR:-~/.secrets}/<type>/<file>. Read on demand,
# never exported. Trailing whitespace is stripped (files cross Windows and
# Linux). This is the single backend hook - swap the body for another store
secret() {
    local d="${SECRETS_DIR:-$HOME/.secrets}" v
    [[ $1 == ?*/?* && $1 != /* ]] || {
        echo "usage: secret <type>/<file>" >&2; return 2; }
    [[ -r "$d/$1" ]] || { echo "secret: '$1' not found in $d" >&2; return 1; }
    v=$(<"$d/$1")
    printf '%s\n' "${v%"${v##*[![:space:]]}"}"
}

# =============================================================================
# dotfiles
# =============================================================================
# Fast-forward this clone; new shells pick up the change (see bashrc check)
alias dotup='git -C "$DOTFILES" pull --ff-only'
