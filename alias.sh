# naparse general alias inventory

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

# =============================================================================
# WAN IP
# =============================================================================
resetwanip() {
    local token
    token=$(secret wanip_token) || return
    # printf is a builtin: token goes via curl's stdin, not its argv (ps)
    printf 'token=%s' "$token" \
        | curl -sS --fail-with-body --data @- "$WANIP_URL/reset"
}
alias wanipstatus='curl -sS "$WANIP_URL/status"'
