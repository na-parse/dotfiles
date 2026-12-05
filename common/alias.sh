# common/alias.sh: interactive aliases and functions, every host

# =============================================================================
# Secrets
# =============================================================================
# Print one secret by name. Read on demand, never exported. This is the single
# backend hook - swap the body to call another secret store later
secret() {
    local f="${SECRETS_DIR:-$HOME/.config/secrets}/$1"
    [[ -r "$f" ]] || { echo "secret: '$1' not found in ${f%/*}" >&2; return 1; }
    cat "$f"
}
