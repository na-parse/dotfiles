# ~/dotfiles/profile: sourced by the ~/.profile stub written by install.sh
# Executed by Bourne-compatible login shells.

if [ -n "$BASH" ] && [ -f "$HOME/.bashrc" ]; then
    . "$HOME/.bashrc"
fi

mesg n 2> /dev/null || true
