# env.sh: scope resolver + environment for every shell (login, interactive,
# and non-interactive such as `ssh host cmd`). Sourced by profile and bashrc
# before any interactive-only setup. POSIX sh: ~/.profile may be read by
# /bin/sh (display managers, xrdp). Runs once per shell.
#
# Scopes, in load order (later overrides earlier):
#   common  os/<os>  group/<name>...  host/<host>  user/<user>  local
# Each scope directory may hold:
#   path      one directory per line (~/ allowed), prepended if it exists
#   env.sh    exports for every shell (POSIX sh)
#   alias.sh  interactive bash only (aliases, functions, shell options)

[ -n "${_df_env_done-}" ] && return 0
_df_env_done=1

DOTFILES="${DOTFILES:-$HOME/dotfiles}"

# Machine facts. Exported so child shells skip the forks (slow on Windows)
if [ -z "${DOTFILES_OS-}" ]; then
    case "${OSTYPE:-$(uname -s)}" in
        msys*|cygwin*|MINGW*|MSYS*|CYGWIN*) DOTFILES_OS=windows ;;
        darwin*|Darwin)                     DOTFILES_OS=macos ;;
        *)                                  DOTFILES_OS=linux ;;
    esac
fi
if [ -z "${DOTFILES_HOST-}" ]; then
    DOTFILES_HOST="${HOSTNAME:-$(uname -n)}"
    DOTFILES_HOST="${DOTFILES_HOST%%.*}"
    case "$DOTFILES_HOST" in
        *[A-Z]*) DOTFILES_HOST=$(printf %s "$DOTFILES_HOST" | tr A-Z a-z) ;;
    esac
fi
export DOTFILES_OS DOTFILES_HOST

# Groups: group/<name>/hosts lists member hosts, one per line (globs allowed)
DOTFILES_GROUPS=""
for _df_g in "$DOTFILES"/group/*/hosts; do
    [ -f "$_df_g" ] || continue
    while IFS= read -r _df_l || [ -n "$_df_l" ]; do
        case "$_df_l" in ''|'#'*) continue ;; esac
        # shellcheck disable=SC2254 # glob match is intended
        case "$DOTFILES_HOST" in
            $_df_l) _df_g="${_df_g%/hosts}"
                    DOTFILES_GROUPS="$DOTFILES_GROUPS ${_df_g##*/}"
                    break ;;
        esac
    done < "$_df_g"
done
DOTFILES_GROUPS="${DOTFILES_GROUPS# }"

# User is not cached: `su` keeps the environment of the calling user
_df_user=$(id -un)
DOTFILES_SCOPES="common os/$DOTFILES_OS"
for _df_g in $DOTFILES_GROUPS; do
    DOTFILES_SCOPES="$DOTFILES_SCOPES group/$_df_g"
done
DOTFILES_SCOPES="$DOTFILES_SCOPES host/$DOTFILES_HOST user/$_df_user local"

# Prepend the existing, not yet present dirs of a path file (first line first)
_df_path() {
    _df_pre=""
    while IFS= read -r _df_d || [ -n "$_df_d" ]; do
        case "$_df_d" in
            ''|'#'*) continue ;;
            '~/'*)   _df_d="$HOME/${_df_d#'~/'}" ;;
        esac
        [ -d "$_df_d" ] || continue
        case ":$PATH:" in *":$_df_d:"*) continue ;; esac
        _df_pre="${_df_pre:+$_df_pre:}$_df_d"
    done < "$1"
    [ -n "$_df_pre" ] && PATH="$_df_pre:$PATH"
    return 0
}

for _df_s in $DOTFILES_SCOPES; do
    [ -f "$DOTFILES/$_df_s/path" ] && _df_path "$DOTFILES/$_df_s/path"
    [ -f "$DOTFILES/$_df_s/env.sh" ] && . "$DOTFILES/$_df_s/env.sh"
done
export PATH

unset -f _df_path
unset _df_g _df_l _df_user _df_s _df_d _df_pre
