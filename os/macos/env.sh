# os/macos/env.sh: exports for every shell on macOS (POSIX sh)

# Homebrew (Apple silicon), what `brew shellenv` sets minus the fork. Kept
# ahead of the system dirs even when /etc/profile's path_helper (login
# shells) has moved an inherited PATH behind them
if [ -x /opt/homebrew/bin/brew ]; then
    export HOMEBREW_PREFIX=/opt/homebrew HOMEBREW_CELLAR=/opt/homebrew/Cellar \
        HOMEBREW_REPOSITORY=/opt/homebrew
    case ":$PATH:" in
        *:/opt/homebrew/bin:*:/usr/bin:*) ;;
        *) PATH="/opt/homebrew/bin:/opt/homebrew/sbin:$PATH" ;;
    esac
fi
